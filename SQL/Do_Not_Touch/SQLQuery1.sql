-- 1. Login: verify salted SHA-256 hashes. Old plaintext passwords still work once
--    (case-sensitive) and are upgraded to a hash automatically on that login.
ALTER PROCEDURE dbo.UserLogin
    @email VARCHAR(150),
    @password VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @person_id INT;
    DECLARE @status VARCHAR(20);
    DECLARE @name VARCHAR(150);
    DECLARE @stored_password VARCHAR(100);
    DECLARE @password_ok BIT = 0;
    DECLARE @salt VARCHAR(32);

    SELECT @person_id = p.person_id,
           @status = p.account_status,
           @name = p.full_name,
           @stored_password = p.[password]
    FROM dbo.Person p
    WHERE p.email = @email;

    IF @stored_password IS NOT NULL
    BEGIN
        IF LEN(@stored_password) = 97 AND SUBSTRING(@stored_password, 33, 1) = '$'
        BEGIN
            -- stored as: 32-char salt + '$' + 64-char SHA-256 hash
            IF CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', LEFT(@stored_password, 32) + @password), 2) = RIGHT(@stored_password, 64)
                SET @password_ok = 1;
        END
        ELSE IF @stored_password = @password COLLATE Latin1_General_CS_AS
        BEGIN
            SET @password_ok = 1;

            SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);
            UPDATE dbo.Person
            SET [password] = @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
            WHERE person_id = @person_id;
        END
    END

    IF @person_id IS NULL OR @password_ok = 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Invalid email or password.' AS Message,
               CAST(NULL AS int) AS PersonId, CAST(NULL AS varchar(150)) AS FullName, CAST(NULL AS varchar(50)) AS Role;
        RETURN;
    END

    IF @status <> 'Active'
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Account is not active. Please contact an administrator.' AS Message,
               @person_id AS PersonId, @name AS FullName, CAST(NULL AS varchar(50)) AS Role;
        RETURN;
    END

    DECLARE @role VARCHAR(50) = 'User';
    IF EXISTS (SELECT 1 FROM dbo.System_Admin WHERE person_id = @person_id) SET @role = 'Admin';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Student WHERE person_id = @person_id) SET @role = 'Student';
    ELSE IF EXISTS (SELECT 1 FROM dbo.GIU_Academic WHERE person_id = @person_id) SET @role = 'Coordinator';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Topic_Provider WHERE person_id = @person_id) SET @role = 'TopicProvider';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Company_Rep WHERE person_id = @person_id) SET @role = 'CompanyRep';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Partner_Professor WHERE person_id = @person_id) SET @role = 'PartnerProfessor';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Interviewer WHERE person_id = @person_id) SET @role = 'Interviewer';

    DECLARE @profile_picture VARCHAR(500);
    SELECT @profile_picture = p.profile_picture FROM dbo.Person p WHERE p.person_id = @person_id;

    SELECT CAST(1 AS bit) AS Success, 'Login successful.' AS Message,
           @person_id AS PersonId, @name AS FullName, @role AS Role, @profile_picture AS ProfilePicture;
END;
GO

-- 2. Register admin: store a hash, and make the two inserts atomic
ALTER PROCEDURE dbo.RegisterSystemAdmin
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30),
    @password VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @salt VARCHAR(32) = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);
    DECLARE @person_id INT;

    BEGIN TRANSACTION;

    INSERT INTO dbo.Person (full_name, email, phone, account_status, [password])
    VALUES (@full_name, @email, @phone, 'Active',
            @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2));

    SET @person_id = SCOPE_IDENTITY();

    INSERT INTO dbo.System_Admin (person_id)
    VALUES (@person_id);

    COMMIT TRANSACTION;

    SELECT CAST(1 AS bit) AS Success, 'System admin account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

-- 3. Add student: store a hash (password stays optional)
ALTER PROCEDURE dbo.AddStudent(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @student_no varchar(20),
    @current_semester int,
    @gpa decimal(3,2),
    @language_level varchar(30),
    @cv varchar(300),
    @program_id int,
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32) = CONVERT(varchar(32), CRYPT_GEN_RANDOM(16), 2);
    DECLARE @stored_password varchar(100) =
        CASE WHEN @password IS NULL THEN NULL
             ELSE @salt + '$' + CONVERT(varchar(64), HASHBYTES('SHA2_256', @salt + @password), 2)
        END;

    INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
    VALUES (@full_name, @email, @phone, 'Active', @stored_password);
    SET @person_id = SCOPE_IDENTITY();

    INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
    VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);

    SELECT CAST(1 AS bit) AS Success, 'Student account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

-- 4. Add partner university: both inserts succeed or neither does
ALTER PROCEDURE AddPartnerUniversity
    (@name varchar(150),
    @country varchar(60),
    @city varchar(60),
    @description varchar(500),
    @partnership_status varchar(30),
    @contact_info varchar(300))
AS
BEGIN
    SET XACT_ABORT ON;
    DECLARE @uni_id int;

    BEGIN TRANSACTION;

    INSERT INTO University (name, country, city, description)
    VALUES (@name, @country, @city, @description);

    SET @uni_id = SCOPE_IDENTITY();

    INSERT INTO Partner_University (uni_id, partnership_status, contact_info)
    VALUES (@uni_id, @partnership_status, @contact_info);

    COMMIT TRANSACTION;

    PRINT 'Partner University added successfully.';
END;
GO

-- 5. Update student profile: force row counts on so the controller's "no student found" check is reliable
ALTER PROCEDURE UpdateStudentProfile
    @person_id int,
    @current_semester int,
    @language_level varchar(30),
    @cv varchar(300)
AS
BEGIN
    SET NOCOUNT OFF;
    UPDATE Student
    SET current_semester = @current_semester,
        language_level = @language_level,
        cv = @cv
    WHERE person_id = @person_id;
    PRINT 'Student profile updated successfully.';
END;
GO

-- 6. View my profile: students without a program still get a profile; no more Person.* (it would expose the password column)
ALTER FUNCTION ViewMyProfile (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT Person.person_id, Person.full_name, Person.email, Person.phone, Person.account_status,
           Student.student_no, Student.current_semester, Student.gpa, Student.language_level, Student.cv,
           Program.name AS program, Department.name AS department, Faculty.name AS faculty
    FROM Person
    INNER JOIN Student ON Person.person_id = Student.person_id
    LEFT JOIN Program ON Student.program_id = Program.program_id
    LEFT JOIN Department ON Program.dept_id = Department.dept_id
    LEFT JOIN Faculty ON Department.faculty_id = Faculty.faculty_id
    WHERE Person.person_id = @person_id
);
GO