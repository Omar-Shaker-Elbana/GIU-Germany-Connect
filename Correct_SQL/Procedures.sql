USE GIU_Germany_Connect;
GO

CREATE FUNCTION dbo.ViewPersonInfo(
    @person_id int
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.person_id,
        P.full_name,
        P.email,
        P.phone,
        P.account_status,
        P.profile_picture,
        
        CASE
            WHEN SA.person_id IS NOT NULL THEN 'System Admin'
            WHEN S.person_id IS NOT NULL THEN 'Student'
            WHEN GA.person_id IS NOT NULL THEN 'GIU Academic'
            WHEN PP.person_id IS NOT NULL THEN 'Partner Professor'
            WHEN CR.person_id IS NOT NULL THEN 'Company Representative'
            WHEN I.person_id IS NOT NULL THEN 'Interviewer'
            WHEN TP.person_id IS NOT NULL THEN 'Topic Provider'
            ELSE 'Unknown'
        END AS person_role,

        S.student_no,
        S.current_semester,
        S.gpa,
        S.language_level,
        S.program_id,

        GA.academic_rank,
        GA.dept_id,

        PP.title,
        PP.pdept_id,

        CR.company_name,
        CR.sector,
        CR.position,
        CR.location,

        I.interviewer_id,
        I.role AS interviewer_role,

        TP.person_id AS topic_provider_id

    FROM Person P
    LEFT JOIN System_Admin SA
        ON P.person_id = SA.person_id
    LEFT JOIN Student S
        ON P.person_id = S.person_id
    LEFT JOIN GIU_Academic GA
        ON P.person_id = GA.person_id
    LEFT JOIN Partner_Professor PP
        ON P.person_id = PP.person_id
    LEFT JOIN Company_Rep CR
        ON P.person_id = CR.person_id
    LEFT JOIN Interviewer I
        ON P.person_id = I.person_id
    LEFT JOIN Topic_Provider TP
        ON P.person_id = TP.person_id

    WHERE P.person_id = @person_id
);
GO

CREATE PROCEDURE dbo.AddStudent(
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
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- Keep the academic fields consistent with the student profile form.
    IF @language_level IS NOT NULL AND @language_level NOT IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Language level must be A1, A2, B1, B2, C1 or C2 (or left not set).' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- Match the semester rule already enforced by dbo.UpdateStudentProfile.
    IF @current_semester IS NOT NULL AND @current_semester NOT BETWEEN 1 AND 20
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Current semester must be between 1 and 20 (or left not set).' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- The table has a CHECK, but validate here so the caller gets an actionable message.
    IF @gpa IS NOT NULL AND @gpa NOT BETWEEN 0 AND 5
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'GPA must be between 0 and 5 (or left not set).' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @program_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Program WHERE program_id = @program_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'The selected program does not exist.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @student_no IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Student WHERE student_no = @student_no)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'A student with this student number already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- The schema has a UNIQUE constraint on student_no and SQL Server allows only one NULL,
    -- so a second student without a number cannot be stored. Explain it instead of failing silently.
    IF @student_no IS NULL AND EXISTS (SELECT 1 FROM dbo.Student WHERE student_no IS NULL)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'A student record without a student number already exists. Enter a student number.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    -- Store the password in the same salted SHA-256 format as dbo.RegisterSystemAdmin
    -- and dbo.UserLogin. A NULL password stays NULL (the web form requires one).
    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
        VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The student account could not be created. Please check the student number and other details, then try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'Student account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

CREATE PROCEDURE dbo.AddGIUAcademic(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @academic_rank varchar(50),
    @dept_id int,
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @dept_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Department WHERE dept_id = @dept_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'The selected department does not exist.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO GIU_Academic(person_id, academic_rank, dept_id)
        VALUES (@person_id, @academic_rank, @dept_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The GIU academic account could not be created. Please check the details and try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'GIU academic account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

CREATE PROCEDURE dbo.AddPartnerProfessor(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @title varchar(50),
    @pdept_id int,
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @pdept_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Partner_Department WHERE pdept_id = @pdept_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'The selected partner department does not exist.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO Partner_Professor(person_id, title, pdept_id)
        VALUES (@person_id, @title, @pdept_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The partner professor account could not be created. Please check the details and try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'Partner professor account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

CREATE PROCEDURE dbo.AddCompanyRep(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @company_name varchar(150),
    @sector varchar(100),
    @position varchar(100),
    @location varchar(100),
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO Company_Rep(person_id, company_name, sector, position, location)
        VALUES (@person_id, @company_name, @sector, @position, @location);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The company representative account could not be created. Please check the details and try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'Company representative account created successfully.' AS Message, @person_id AS PersonId;
END;
GO


CREATE PROCEDURE UpdatePersonContact(@person_id int, @email varchar(150)
, @phone varchar(30)) 
AS
BEGIN
UPDATE Person
    SET email = @email, phone = @phone
    WHERE person_id = @person_id;
 PRINT 'Contact details updated successfully.'  
end;
GO

CREATE PROCEDURE dbo.UpdateAccountStatus(@person_id int, @account_status varchar(20))
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Person WHERE person_id = @person_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Person not found.' AS Message;
        RETURN;
    END

    UPDATE Person SET account_status = @account_status WHERE person_id = @person_id;
    SELECT CAST(1 AS bit) AS Success, 'Account status updated to ' + @account_status + '.' AS Message;
END;
GO

CREATE PROCEDURE dbo.UserLogin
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

            -- legacy plaintext password: upgrade it to a salted hash on this login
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

CREATE PROCEDURE dbo.RegisterSystemAdmin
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

CREATE PROCEDURE dbo.UpdateProfilePicture
    @person_id INT,
    @profile_picture VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Person WHERE person_id = @person_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'User not found.' AS Message;
        RETURN;
    END

    UPDATE dbo.Person
    SET profile_picture = @profile_picture
    WHERE person_id = @person_id;

    SELECT CAST(1 AS bit) AS Success, 'Profile picture updated successfully.' AS Message;
END;
GO

CREATE PROCEDURE RegisterTopicProvider(@person_id int)
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Topic_Provider WHERE person_id = @person_id)
    BEGIN
        INSERT INTO Topic_Provider(person_id) VALUES (@person_id);
        PRINT 'User Registered';
    END
    ELSE
    BEGIN
        PRINT 'User Already Registered';
    END
end;
GO
CREATE PROCEDURE RegisterInterviewer(@person_id int, @role varchar(100))
AS
BEGIN


IF NOT EXISTS(SELECT 1 FROM Interviewer WHERE person_id = @person_id)
BEGIN
    INSERT INTO Interviewer(person_id,role) VALUES(@person_id,@role);
     PRINT 'Interviewer registered successfully';
END
ELSE
    BEGIN
        PRINT 'User is already registered as an interviewer';
    END
end;
GO
CREATE PROCEDURE AddFaculty(@name varchar(150), @description varchar(500))
AS
BEGIN
    Insert INTO Faculty(name,description) VALUES (@name,@description);
    PRINT 'Faculty Added';
END;
GO
CREATE PROCEDURE AddDepartment(@name varchar(150), @description varchar(500),
@faculty_id int)
AS
BEGIN
   
    INSERT INTO Department (name, description, faculty_id)
    VALUES (@name, @description, @faculty_id);
    PRINT 'Department Created';
end;
GO
CREATE PROCEDURE AddProgram
    @name varchar(150),
    @degree_level varchar(30),
    @total_credit_hours int,
    @description varchar(500),
    @dept_id int
AS
BEGIN
    SET XACT_ABORT ON;

    -- Value rules (the table has no CHECK constraints, so they are enforced here).
    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' OR @dept_id IS NULL
        THROW 50003, 'Program name and department are required.', 1;

    IF @degree_level IS NULL OR @degree_level NOT IN ('Bachelor', 'Master', 'PhD')
       OR @total_credit_hours IS NULL OR @total_credit_hours NOT BETWEEN 1 AND 1000
        THROW 50003, 'Degree level or credit hours are not allowed.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM Department WHERE dept_id = @dept_id)
            THROW 50003, 'The selected department does not exist.', 1;

        -- The table has no UNIQUE constraint, so the duplicate check is locked and done here.
        IF EXISTS (SELECT 1 FROM Program WITH (UPDLOCK, HOLDLOCK) WHERE name = @name AND dept_id = @dept_id)
            THROW 50002, 'This department already has a program with that name.', 1;

        INSERT INTO Program (name, degree_level, total_credit_hours, description, dept_id)
        VALUES (@name, @degree_level, @total_credit_hours, @description, @dept_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    PRINT 'Program Created';
END;
GO
CREATE PROCEDURE ClassifyProgram( @program_id int,@field_id int)
AS
BEGIN
    INSERT INTO Program_Field (program_id, field_id)
    VALUES (@program_id, @field_id);
    
    PRINT 'Program classified successfully.' ;
END;
GO

CREATE PROCEDURE AddCourse(@code varchar(20),
    @title varchar(150),
    @credit_hours int,
    @level int,
    @program_id int)
AS
BEGIN
    SET XACT_ABORT ON;

    -- Every field is required: a course must have a code, a title and belong to a program.
    IF @code IS NULL OR LTRIM(RTRIM(@code)) = ''
       OR @title IS NULL OR LTRIM(RTRIM(@title)) = ''
       OR @credit_hours IS NULL OR @level IS NULL OR @program_id IS NULL
        THROW 50003, 'Code, title, credit hours, level and program are required.', 1;

    -- The table has no CHECK on level or an upper bound on credit hours, so they are enforced here.
    IF @credit_hours NOT BETWEEN 1 AND 30
        THROW 50003, 'Credit hours must be between 1 and 30.', 1;

    IF @level NOT BETWEEN 1 AND 10
        THROW 50003, 'Level must be between 1 and 10.', 1;

    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50003, 'The selected program does not exist.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- The UNIQUE constraint on Course.code remains the final protection. This locked
        -- check turns the normal duplicate case into a clear, custom error.
        IF EXISTS (SELECT 1 FROM Course WITH (UPDLOCK, HOLDLOCK) WHERE code = @code)
            THROW 50002, 'A course with that code already exists.', 1;

        INSERT INTO Course (code, title, credit_hours, level, program_id)
        VALUES (@code, @title, @credit_hours, @level, @program_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        -- A concurrent insert can still reach the unique constraint; translate that
        -- duplicate-key error into the same user-facing message.
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'A course with that code already exists.', 1;

        THROW;
    END CATCH

    PRINT'Course added successfully.';
END;
GO

CREATE PROCEDURE AddPrerequisite(@course_id int,
    @prereq_course_id int)
AS
BEGIN
    INSERT INTO Prerequisite (course_id, prereq_course_id)
    VALUES (@course_id, @prereq_course_id);
    
    PRINT 'Prerequisite added successfully.';
END;
GO


CREATE PROCEDURE AddField(@name varchar(100),
    @description varchar(500))
AS
BEGIN
    
    INSERT INTO Field (name, description)
    VALUES (@name, @description);
    
   
    PRINT 'Field added successfully.';
END;
GO

CREATE PROCEDURE AddResearchArea (@name varchar(150),@description varchar(500),@field_id int)
AS
BEGIN
    
    INSERT INTO Research_Area (name, description, field_id)
    VALUES (@name, @description, @field_id);
    PRINT 'Research Area added successfully.';
END;
GO

CREATE PROCEDURE AddSkill(@name varchar(100),@category varchar(50),@description varchar(500))
AS
BEGIN
    
    SET XACT_ABORT ON;

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = ''
        THROW 50003, 'Skill name is required.', 1;

    BEGIN TRANSACTION;

    -- The table has no UNIQUE constraint on name, so the duplicate check is locked and done here.
    IF EXISTS (SELECT 1 FROM Skill WITH (UPDLOCK, HOLDLOCK) WHERE name = @name)
        THROW 50002, 'A skill with that name already exists.', 1;

    INSERT INTO Skill (name, category, description)
    VALUES (@name, @category, @description);

    COMMIT TRANSACTION;

    PRINT 'Skill added successfully.';
END;
GO


CREATE PROCEDURE AddPartnerUniversity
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

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' OR @country IS NULL OR LTRIM(RTRIM(@country)) = ''
       OR @city IS NULL OR LTRIM(RTRIM(@city)) = ''
        THROW 50003, 'University name, country and city are required.', 1;

    -- The table has no CHECK on the status, so it is enforced here.
    IF @partnership_status IS NULL OR @partnership_status NOT IN ('Active', 'Pending', 'Inactive')
        THROW 50003, 'Partnership status is not allowed.', 1;

    -- Both inserts succeed together or neither is kept.
    BEGIN TRY
        BEGIN TRANSACTION;

        -- The table has no UNIQUE constraint, so the duplicate check is locked and done here.
        IF EXISTS (SELECT 1 FROM University WITH (UPDLOCK, HOLDLOCK) WHERE name = @name AND country = @country)
            THROW 50002, 'A university with that name already exists in that country.', 1;

        INSERT INTO University (name, country, city, description)
        VALUES (@name, @country, @city, @description);

        SET @uni_id = SCOPE_IDENTITY();

        INSERT INTO Partner_University (uni_id, partnership_status, contact_info)
        VALUES (@uni_id, @partnership_status, @contact_info);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    PRINT 'Partner University added successfully.';
END;
GO

CREATE PROCEDURE AddPartnerDepartment
    (@name varchar(150),
    @description varchar(500),
    @partner_uni_id int)
AS
BEGIN
   
    INSERT INTO Partner_Department (name, description, partner_uni_id)
    VALUES (@name, @description, @partner_uni_id);
    
   PRINT 'Partner Department added successfully.' ;
END;
GO

CREATE PROCEDURE AddPartnerProgram
   ( @name varchar(150),
    @degree_level varchar(30),
    @description varchar(500),
    @pdept_id int,
    @field_id int)
AS
BEGIN
    DECLARE @pprog_id int;
    
    INSERT INTO Partner_Program (name, degree_level, description, pdept_id)
    VALUES (@name, @degree_level, @description, @pdept_id);
    
    SET @pprog_id = SCOPE_IDENTITY();
    
    INSERT INTO Partner_Program_Field (pprog_id, field_id)
    VALUES (@pprog_id, @field_id);
    
   PRINT 'Partner Program added and classified successfully.';
END;
GO

CREATE FUNCTION GetUserStatsByRole()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        RoleName AS Role, 
        COUNT(person_id) AS NumberOfPersons,
        SUM(CASE WHEN account_status = 'Active' THEN 1 
        ELSE 0 
        END) AS ActiveAccounts
    FROM (
        SELECT 'Student' AS RoleName, P.person_id, P.account_status FROM Person P INNER JOIN Student S ON P.person_id = S.person_id
        UNION ALL

        SELECT 'GIU Academic', P.person_id , P.account_status FROM Person P INNER JOIN GIU_Academic G ON P.person_id = G.person_id
        UNION ALL
        SELECT 'Partner Professor', P.person_id, P.account_status FROM Person P INNER JOIN Partner_Professor PP ON P.person_id = PP.person_id
        UNION ALL
        SELECT 'Company Representative' , P.person_id, P.account_status FROM Person P INNER JOIN Company_Rep CR ON P.person_id = CR.person_id
        UNION ALL
        SELECT 'Interviewer', P.person_id , P.account_status FROM Person P INNER JOIN Interviewer I ON P.person_id = I.person_id
        UNION ALL
        SELECT 'Topic Provider'  , P.person_id, P.account_status FROM Person P INNER JOIN Topic_Provider TP ON P.person_id = TP.person_id
    ) AS UserRoles
    GROUP BY RoleName
);
GO

CREATE PROCEDURE SendNotification
    (@recipient_id int,
    @message varchar(500),
    @category varchar(30),
    @urgency varchar(20))
AS
BEGIN
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES (@message, GETDATE(), @category, @urgency, 'Unread', @recipient_id);
    
    PRINT 'Notification sent successfully.' ;
END;
GO

-- 2. (GIU Academic)

CREATE PROCEDURE dbo.CreateMobilityAgreement (
    @title varchar(200),
    @scope varchar(500),
    @start_date date,
    @end_date date,
    @partner_uni_id int,
    @coordinator_id int,
    @exchange_terms varchar(500),
    @double_degree_terms varchar(500),
    @seat_quota int,
    @tuition_arrangement varchar(300)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @seat_quota IS NULL OR @seat_quota <= 0
        THROW 50003, 'Seat quota must be greater than 0. Enter a positive number of student seats.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Partner_University WHERE uni_id = @partner_uni_id)
        THROW 50003, 'Selected partner university does not exist. Choose a valid partner university from the list.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.GIU_Academic WHERE person_id = @coordinator_id)
        THROW 50003, 'Coordinator account was not found. Log in with a valid Cooperation Coordinator account.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @agreement_id int;

        INSERT INTO dbo.Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);

        SET @agreement_id = SCOPE_IDENTITY();

        INSERT INTO dbo.Mobility_Agreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
        VALUES (@agreement_id, @exchange_terms, @double_degree_terms, @seat_quota, @tuition_arrangement);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE CreateResearchAgreement(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @ip_terms varchar(500), @funding_framework varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
    
    SET @agreement_id = SCOPE_IDENTITY();
    
    INSERT INTO Research_Agreement (agreement_id, ip_terms, funding_framework)
    VALUES (@agreement_id, @ip_terms, @funding_framework);
    
    PRINT 'Research Agreement created successfully.';
END;
GO
CREATE PROCEDURE CreateGeneralMoU(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @intent varchar(500), @collab_scope varchar(500), @renewal_terms varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
 
    SET @agreement_id = SCOPE_IDENTITY();
    INSERT INTO General_MoU (agreement_id, intent, collab_scope, renewal_terms)
    VALUES (@agreement_id, @intent, @collab_scope, @renewal_terms);
    
    PRINT 'General MoU created successfully.';
END;
GO

CREATE PROCEDURE AddAgreementProgram(@agreement_id int, @program_id int)
AS
BEGIN
    INSERT INTO Mob_Agr_Program (agreement_id, program_id)
     VALUES (@agreement_id, @program_id);
    PRINT 'Program added to agreement successfully.';
END;
GO

CREATE PROCEDURE AddAgreementSemester (@agreement_id int, @semester varchar(30))
AS
BEGIN
    INSERT INTO Mob_Agr_Semester (agreement_id, semester)
    VALUES (@agreement_id, @semester);
    PRINT 'Semester added to agreement successfully.';
END;
GO

CREATE PROCEDURE AddAgreementResearchArea(@agreement_id int,@area_id int)
AS
BEGIN
    INSERT INTO Res_Agr_Area (agreement_id, area_id)
    VALUES (@agreement_id, @area_id);
    PRINT 'Research area added to agreement successfully.';
END;
GO


CREATE PROCEDURE dbo.UpdateAgreementStatus (
    @agreement_id int,
    @status varchar(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @status NOT IN ('Active', 'Expired', 'Terminated', 'Suspended')
        THROW 50003, 'Invalid agreement status. Choose Active, Expired, Terminated, or Suspended.', 1;

    UPDATE dbo.Cooperation_Agreement
    SET status = @status
    WHERE agreement_id = @agreement_id;

    IF @@ROWCOUNT = 0
        THROW 50003, 'Agreement not found. Verify the agreement ID and try again.', 1;
END;
GO

-- Check Before Submission
CREATE FUNCTION GetExpiringAgreements(@days_ahead int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        CA.title AS Agreement,
        U.name AS PartnerUniversity,
        CASE 
            WHEN MA.agreement_id IS NOT NULL THEN 'Mobility'
            WHEN RA.agreement_id IS NOT NULL THEN 'Research'
            WHEN GM.agreement_id IS NOT NULL THEN 'General MoU'
        END AS Type,
        CA.end_date AS EndDate,
        DATEDIFF(day, GETDATE(), CA.end_date) AS DaysRemaining
    FROM Cooperation_Agreement CA
    JOIN University U ON CA.partner_uni_id = U.uni_id
    LEFT JOIN Mobility_Agreement MA ON CA.agreement_id = MA.agreement_id
    LEFT JOIN Research_Agreement RA ON CA.agreement_id = RA.agreement_id
    LEFT JOIN General_MoU GM ON CA.agreement_id = GM.agreement_id
    WHERE DATEDIFF(day, GETDATE(), CA.end_date) BETWEEN 0 AND @days_ahead
);
GO

-- 9) View the complete cooperation history with a partner university
CREATE FUNCTION ViewPartnerHistory(@partner_uni_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        'Agreement' AS Type, CA.title AS Title, CA.start_date AS StartDate, CA.end_date AS EndDate, CA.status AS Status
    FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Opportunity', O.title, O.app_open_date, O.app_close_date, O.status
    FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Professor Visit', V.purpose, V.start_date, V.end_date, V.status
    FROM Professor_Visit V 
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PD.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Research Project', RP.title, RP.start_date, RP.end_date, RP.status
    FROM Research_Project RP 
    INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id
    INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
);
GO

CREATE FUNCTION GetAgreementSeatUsage(@agreement_id int)
RETURNS decimal(5,2)
AS
BEGIN
    DECLARE @quota int;
    DECLARE @used int;
    DECLARE @usage decimal(5,2);

    SELECT @quota = seat_quota 
    FROM Mobility_Agreement 
    WHERE agreement_id = @agreement_id;

    IF @quota IS NULL OR @quota = 0
        RETURN 0.00;

    SELECT @used = COUNT(A.app_id)
    FROM Opportunity O
    JOIN Application A ON O.opp_id = A.opp_id
    WHERE O.agreement_id = @agreement_id AND A.status = 'Accepted';

    SET @usage = (@used*100.00) / @quota;
    
    RETURN @usage;
END;
GO

CREATE PROCEDURE dbo.ScheduleProfessorVisit (
    @partner_prof_id int,
    @host_faculty_id int,
    @coordinator_id int,
    @agreement_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300),
    @travel_arr varchar(300),
    @accommodation_arr varchar(300)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50003, 'Visit start date cannot be in the past. Choose today or a future date.', 1;

    DECLARE @ag_status varchar(30), @ag_uni_id int;
    SELECT @ag_status = status, @ag_uni_id = partner_uni_id
    FROM dbo.Cooperation_Agreement
    WHERE agreement_id = @agreement_id;

    IF @ag_uni_id IS NULL
        THROW 50003, 'Selected cooperation agreement does not exist. Choose a valid agreement.', 1;

    IF @ag_status <> 'Active'
        THROW 50003, 'Visits can only be scheduled under an Active agreement. Select an Active agreement.', 1;

    DECLARE @prof_uni_id int;
    SELECT @prof_uni_id = PD.partner_uni_id
    FROM dbo.Partner_Professor PP
    INNER JOIN dbo.Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PP.person_id = @partner_prof_id;

    IF @prof_uni_id IS NULL
        THROW 50003, 'Selected partner professor was not found. Choose a valid professor.', 1;

    IF @prof_uni_id <> @ag_uni_id
        THROW 50003, 'Selected professor does not belong to the agreement''s partner university. Choose a professor from the matching university.', 1;

    INSERT INTO dbo.Professor_Visit (start_date, end_date, purpose, travel_arr, accommodation_arr, status, partner_prof_id, host_faculty_id, coordinator_id, agreement_id)
    VALUES (@start_date, @end_date, @purpose, @travel_arr, @accommodation_arr, 'Scheduled', @partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id);
END;
GO

CREATE PROCEDURE dbo.AddAgendaItem (
    @visit_id int,
    @activity_type varchar(30),
    @title varchar(200),
    @date_time datetime,
    @location varchar(100),
    @audience varchar(100)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_start date, @v_end date;
    SELECT @v_start = start_date, @v_end = end_date
    FROM dbo.Professor_Visit
    WHERE visit_id = @visit_id;

    IF @v_start IS NULL
        THROW 50003, 'Visit not found. Verify the visit ID and try again.', 1;

    IF CAST(@date_time AS DATE) < @v_start OR CAST(@date_time AS DATE) > @v_end
        THROW 50003, 'Activity date must fall between the visit start and end dates. Adjust the date and time to match the visit window.', 1;

    DECLARE @seq_no int;
    SELECT @seq_no = ISNULL(MAX(seq_no), 0) + 1 FROM dbo.Agenda_Item WHERE visit_id = @visit_id;

    INSERT INTO dbo.Agenda_Item (visit_id, seq_no, activity_type, title, date_time, location, audience)
    VALUES (@visit_id, @seq_no, @activity_type, @title, @date_time, @location, @audience);
END;
GO

CREATE PROCEDURE NotifyVisitAgenda(@visit_id int)
AS
BEGIN
    DECLARE @partner_prof_id int, @coordinator_id int;
    SELECT @partner_prof_id = partner_prof_id, @coordinator_id = coordinator_id
    FROM Professor_Visit
    WHERE visit_id = @visit_id;
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES ('Your visit agenda has been updated.', GETDATE(), 'Visit Agenda', 'Medium', 'Unread', @partner_prof_id);
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES ('The visit agenda you are coordinating has been updated.', GETDATE(), 'Visit Agenda', 'Medium', 'Unread', @coordinator_id);
    
    PRINT 'Notifications sent successfully.';
END;
GO

CREATE PROCEDURE dbo.UpdateVisitStatus (
    @visit_id int,
    @status varchar(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @status NOT IN ('Pending', 'Scheduled', 'Completed', 'Cancelled')
        THROW 50003, 'Invalid visit status. Choose Pending, Scheduled, Completed, or Cancelled.', 1;

    UPDATE dbo.Professor_Visit
    SET status = @status
    WHERE visit_id = @visit_id;

    IF @@ROWCOUNT = 0
        THROW 50003, 'Visit not found. Verify the visit ID and try again.', 1;
END;
GO

CREATE PROCEDURE CompleteProfessorVisit
    @visit_id int,
    @follow_up_report varchar(1000)
AS
BEGIN
    UPDATE Professor_Visit
    SET status = 'Completed', follow_up_report = @follow_up_report
    WHERE visit_id = @visit_id;
    PRINT 'Visit completed successfully.';
END;
GO

CREATE PROCEDURE AddVisitOutcome(@visit_id int,@outcome varchar(200))
AS
BEGIN
    INSERT INTO Visit_Outcome (visit_id, outcome)
    VALUES (@visit_id, @outcome);
    PRINT 'Visit outcome added successfully.';
END;
GO

CREATE FUNCTION ViewVisitsInPeriod(@start_date date, @end_date date)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        P.full_name AS Professor,
        U.name AS University,
        F.name AS HostFaculty,
        V.start_date,
        V.end_date,
        V.status,
        (SELECT COUNT(*) FROM Agenda_Item AI WHERE AI.visit_id = V.visit_id) AS NumberOfAgendaItems
    FROM Professor_Visit V
    INNER JOIN Person P ON V.partner_prof_id = P.person_id
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    INNER JOIN University U ON PD.partner_uni_id = U.uni_id
    INNER JOIN Faculty F ON V.host_faculty_id = F.faculty_id
    WHERE V.start_date >= @start_date AND V.end_date <= @end_date
);
GO


CREATE FUNCTION GetFacultyDashboard(@faculty_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        (SELECT COUNT(S.person_id) FROM Student S INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS NumberOfStudents,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS NumberOfApplications,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id AND A.status = 'Accepted') AS AcceptedApplications,
        
        (SELECT COUNT(Part.part_id) FROM Participation Part INNER JOIN Application A ON Part.app_id = A.app_id INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id AND Part.status = 'Active') AS ActiveParticipations,
        
        (SELECT COUNT(V.visit_id) FROM Professor_Visit V WHERE V.host_faculty_id = @faculty_id) AS ProfessorVisits,
        
        (SELECT COUNT(DISTINCT RP.project_id) FROM Research_Project RP INNER JOIN GIU_Participates GP ON RP.project_id = GP.project_id INNER JOIN GIU_Academic GA ON GP.academic_id = GA.person_id INNER JOIN Department D ON GA.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS ResearchProjects
);
GO

CREATE FUNCTION GetPartnerDashboard()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        U.name AS PartnerUniversity,
        (SELECT COUNT(*) FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = PU.uni_id AND CA.status = 'Active') AS ActiveAgreements,
        
        (SELECT COUNT(*) FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS Opportunities,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Opportunity O ON A.opp_id = O.opp_id INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id AND A.status = 'Accepted') AS AcceptedStudents,
        
        (SELECT COUNT(*) FROM Professor_Visit V INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id WHERE PD.partner_uni_id = PU.uni_id) AS Visits,
        
        (SELECT COUNT(*) FROM Research_Project RP INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS ResearchProjects
    FROM Partner_University PU
   INNER JOIN University U ON PU.uni_id = U.uni_id
);
GO

CREATE FUNCTION GetTopPartners(@top_n int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (@top_n)
        U.name AS PartnerUniversity,
        COUNT(A.app_id) AS AcceptedStudents
    FROM Partner_University PU
    INNER JOIN University U ON PU.uni_id = U.uni_id
    INNER JOIN Cooperation_Agreement CA ON PU.uni_id = CA.partner_uni_id
    INNER JOIN Opportunity O ON CA.agreement_id = O.agreement_id
    INNER JOIN Application A ON O.opp_id = A.opp_id
    WHERE A.status = 'Accepted'
    GROUP BY U.name
    ORDER BY AcceptedStudents DESC
);
GO

CREATE FUNCTION RankPartnersByActivity()
RETURNS TABLE
AS
RETURN
(
    SELECT
        U.name AS PartnerUniversity,
        A.TotalActivities,
        RANK() OVER (ORDER BY A.TotalActivities DESC) AS ActivityRank
    FROM Partner_University PU
    INNER JOIN University U ON PU.uni_id = U.uni_id
    CROSS APPLY
    (
        SELECT
            (SELECT COUNT(*) FROM Cooperation_Agreement CA
             WHERE CA.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Opportunity O
             INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Professor_Visit V
             INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
             INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
             WHERE PD.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Research_Project RP
             INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id
             INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)
            AS TotalActivities
    ) A
);
GO



CREATE FUNCTION GetMobilityTrend()
RETURNS TABLE
AS
RETURN
(
    SELECT
        Y1.MobilityYear AS [Year],
        Y1.MobilitiesCount AS NumberOfMobilities,

        ISNULL(
            Y1.MobilitiesCount - Y2.MobilitiesCount,
            Y1.MobilitiesCount
        ) AS ChangeFromPreviousYear

    FROM
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y1

    LEFT JOIN
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y2
        ON Y1.MobilityYear = Y2.MobilityYear + 1
);
GO


-- 3. (GIU Academic)
CREATE OR ALTER PROCEDURE dbo.CreateShortProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @duration VARCHAR(50),
    @location VARCHAR(100),
    @hosting_arrangements VARCHAR(300),
    @host_uni_id INT,
    @eligible_program_ids VARCHAR(500) = NULL
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Short Program','Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        -- Make the opportunity visible on the students' "Eligible Opportunities" page.
        IF @eligible_program_ids IS NOT NULL
            INSERT INTO Opp_Eligible_Program (opp_id, program_id)
            SELECT DISTINCT @new_opp_id, TRY_CAST(LTRIM(RTRIM([value])) AS INT)
            FROM STRING_SPLIT(@eligible_program_ids, ',')
            WHERE TRY_CAST(LTRIM(RTRIM([value])) AS INT) IS NOT NULL;

        INSERT INTO Short_Program (opp_id, duration, [location], hosting_arrangements, host_uni_id)
        VALUES (@new_opp_id, @duration, @location, @hosting_arrangements, @host_uni_id);

        COMMIT TRANSACTION;

        SELECT @new_opp_id AS opp_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.CreateMobilityProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @mobility_type VARCHAR(50),
    @duration VARCHAR(50),
    @sending_uni_id INT,
    @host_uni_id INT,
    @eligible_program_ids VARCHAR(500) = NULL
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Mobility Program','Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        -- Make the opportunity visible on the students' "Eligible Opportunities" page.
        IF @eligible_program_ids IS NOT NULL
            INSERT INTO Opp_Eligible_Program (opp_id, program_id)
            SELECT DISTINCT @new_opp_id, TRY_CAST(LTRIM(RTRIM([value])) AS INT)
            FROM STRING_SPLIT(@eligible_program_ids, ',')
            WHERE TRY_CAST(LTRIM(RTRIM([value])) AS INT) IS NOT NULL;

        INSERT INTO Mobility_Program (opp_id, mobility_type, duration, sending_uni_id, host_uni_id)
        VALUES (@new_opp_id, @mobility_type, @duration, @sending_uni_id, @host_uni_id);

        COMMIT TRANSACTION;

        SELECT @new_opp_id AS opp_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE PROCEDURE AddOpportunityField
    @opp_id INT,
    @field_id INT
AS
BEGIN
    INSERT INTO Opp_Field (opp_id, field_id)
    VALUES (@opp_id, @field_id);
    
    SELECT 'Confirmation: Field added successfully' AS Message;
END;
GO

CREATE PROCEDURE AddEligibleProgram
    @opp_id INT,
    @program_id INT
AS
BEGIN
    INSERT INTO Opp_Eligible_Program (opp_id, program_id)
    VALUES (@opp_id, @program_id);
    
    SELECT 'Confirmation: Eligible program added successfully' AS Message;
END;
GO
CREATE PROCEDURE AddOpportunityPrerequisite
    @opp_id INT,
    @course_id INT

AS
BEGIN
    INSERT INTO Opp_Prereq_Course (opp_id, course_id)
    VALUES (@opp_id, @course_id);
    

    SELECT 'Prerequisite course added successfully' AS Message;
END;
GO

CREATE PROCEDURE AddRequiredSkill
    @opp_id INT,
    @skill_id INT
AS
BEGIN

    INSERT  INTO Opp_Skill  (opp_id, skill_id)
    VALUES (@opp_id, @skill_id) ;
    
    SELECT ' Required skill added successfully' AS Message;
END;
GO

CREATE PROCEDURE  AddLanguageRequirement
    @opp_id INT,
    @language_req VARCHAR(50)
AS
BEGIN
     INSERT INTO  Opp_Language_Req (opp_id,  language_req)
      VALUES (@opp_id, @language_req);
    
    SELECT 'Language requirement added successfully' AS Message ;

END;
GO

CREATE PROCEDURE  AddRelevantDate
     @opp_id INT, 
    @relevant_date DATE
AS
BEGIN
    INSERT  INTO Opp_Relevant_Date    (opp_id, relevant_date)
    VALUES (@opp_id, @relevant_date);
    
    SELECT 'Relevant date added successfully' AS Message;
END;
GO

CREATE PROCEDURE UpdateOpportunityStatus
    @opp_id   INT ,
    @status  VARCHAR(30)
AS
BEGIN
       UPDATE Opportunity
      SET status= @status
    WHERE opp_id = @opp_id;
    
    SELECT 'Opportunity status updated successfully' AS Message;
END;
GO
CREATE FUNCTION ViewOpportunityApplications (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        a.app_id AS application,
        p.full_name AS student_name,
        COALESCE(prog.name, 'No program') AS program,
        s.gpa,
        a.app_date AS application_date,
        a.status,
        (SELECT COUNT(*) FROM Application_Document d WHERE d.app_id = a.app_id) AS uploaded_documents
    FROM Application a
    INNER JOIN Student s ON a.student_id = s.person_id
    INNER JOIN Person p ON s.person_id = p.person_id
    LEFT JOIN Program prog ON s.program_id = prog.program_id
    WHERE a.opp_id = @opp_id
);
GO

CREATE PROCEDURE ScheduleInterview
    @app_id INT,
    @date DATE,
    @time TIME,
    @location_mode VARCHAR(30)
AS
BEGIN
    INSERT INTO Interview (app_id, date, time, location_mode)
    VALUES (@app_id, @date, @time, @location_mode);
    
    DECLARE @new_interview_id INT;
    SET @new_interview_id = SCOPE_IDENTITY();
    
    SELECT @new_interview_id AS interview_id;
END;
GO

CREATE PROCEDURE AssignInterviewer
    @interview_id INT,
    @interviewer_id INT
AS
BEGIN
    INSERT INTO Conducts_Interview (interviewer_id, interview_id)
    VALUES (@interviewer_id, @interview_id);
    
    SELECT 'Interviewer assigned successfully' AS Message;
END;
GO

CREATE PROCEDURE DecideApplication
    @app_id INT,
    @status VARCHAR(20)
AS
BEGIN
    DECLARE @opp_id INT, @student_id INT;

    SELECT @opp_id = opp_id, @student_id = student_id
    FROM Application
    WHERE app_id = @app_id;

    IF @opp_id IS NULL
    BEGIN
        PRINT 'Application not found.';
        RETURN;
    END;

    IF @status = 'Accepted'
       AND dbo.GetRemainingCapacity(@opp_id) <= 0
    BEGIN
        PRINT 'Cannot accept application. The opportunity is full.';
        RETURN;
    END;

    IF @status = 'Accepted'
       AND EXISTS (
            SELECT 1
            FROM Thesis_Topic
            WHERE opp_id = @opp_id
       )
       AND dbo.HasAcceptedThesis(@student_id) = 1
    BEGIN
        PRINT 'Cannot accept application. The student already has an accepted thesis.';
        RETURN;
    END;

    UPDATE Application
    SET status = @status, decision_date = CURRENT_TIMESTAMP
    WHERE app_id = @app_id;
    
    SELECT 'Application decision recorded successfully' AS Message;
END;
GO

CREATE FUNCTION GetRemainingCapacity (@opp_id INT)
RETURNS  INT
AS
BEGIN
      DECLARE @capacity INT;
     DECLARE @accepted  INT ;
    
    SELECT @capacity = capacity  FROM Opportunity WHERE opp_id   = @opp_id;
    
    SELECT @accepted = COUNT(*) FROM Application 
    WHERE opp_id = @opp_id AND status = 'Accepted';
    
    RETURN @capacity - @accepted;
END;
GO
CREATE PROCEDURE CreateParticipation
    @app_id INT,
    @start_date DATE,
    @end_date DATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @opp_id INT, @opp_type VARCHAR(50), @host_uni_id INT, @new_part_id INT;

    IF NOT EXISTS (
        SELECT 1
        FROM Application
        WHERE app_id = @app_id AND status = 'Accepted'
    )
    BEGIN
        PRINT 'Cannot create participation. The application is not accepted.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @opp_id = a.opp_id, @opp_type = o.type
        FROM Application a
        INNER JOIN Opportunity o ON o.opp_id = a.opp_id
        WHERE a.app_id = @app_id;

        INSERT INTO Participation ([status], start_date, end_date, app_id)
        VALUES ('Active', @start_date, @end_date, @app_id);

        SET @new_part_id = SCOPE_IDENTITY();

        IF @opp_type = 'Mobility Program'
        BEGIN
            SELECT @host_uni_id = host_uni_id
            FROM Mobility_Program
            WHERE opp_id = @opp_id;

            INSERT INTO Mobility (part_id, host_uni_id)
            VALUES (@new_part_id, @host_uni_id);
        END;
        ELSE IF @opp_type = 'Short Program'
        BEGIN
            INSERT INTO Program_Participation (part_id)
            VALUES (@new_part_id);
        END;

        COMMIT TRANSACTION;
        SELECT @new_part_id AS part_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE UpdateMobilityStatus
    @part_id INT,
    @pre_travel_status VARCHAR(50),
    @during_status VARCHAR(50),
    @post_status VARCHAR(50),
    @final_outcome VARCHAR(300)
AS
BEGIN
    UPDATE Mobility
    SET pre_travel_status = @pre_travel_status,
        during_status = @during_status,
        post_status = @post_status,
        final_outcome = @final_outcome
    WHERE part_id = @part_id;
    
    SELECT 'Mobility status updated successfully' AS Message;
END;
GO

CREATE PROCEDURE UpdateProgramParticipation
    @part_id INT,
    @payment_status VARCHAR(30),
    @visa_status VARCHAR(30),
    @travel_status VARCHAR(30)
AS
BEGIN
    UPDATE Program_Participation
    SET payment_status = @payment_status,
        visa_status = @visa_status,
        travel_status = @travel_status
    WHERE part_id = @part_id;
    
    SELECT 'Program participation updated successfully' AS Message;
END;
GO

CREATE PROCEDURE RecordCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @host_credits DECIMAL(4,1),
    @transferred_credits DECIMAL(4,1),
    @giu_course_id INT
AS
BEGIN
    INSERT INTO Course_Equivalency (part_id, host_course_title, host_credits, transferred_credits, giu_course_id, approval_status)
    VALUES (@part_id, @host_course_title, @host_credits, @transferred_credits, @giu_course_id, 'Pending');
    
    SELECT 'Course equivalency recorded successfully' AS Message;
END;
GO

CREATE PROCEDURE DecideCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @approval_status VARCHAR(30)
AS
BEGIN
    UPDATE Course_Equivalency
    SET approval_status = @approval_status
    WHERE part_id = @part_id AND host_course_title = @host_course_title;
    
    SELECT 'Course equivalency decision recorded successfully' AS Message;
END;
GO
CREATE FUNCTION GetTransferredCredits (@part_id INT)
RETURNS DECIMAL(5,1)
AS
BEGIN
    DECLARE @total DECIMAL(5,1);
    
    SELECT @total = SUM(transferred_credits)
    FROM Course_Equivalency
    WHERE part_id = @part_id AND approval_status = 'Approved';
    
    IF @total IS NULL
        SET @total = 0;
        
    RETURN @total;
END;
GO

CREATE PROCEDURE LinkFundingToMobility
    @fund_id INT,
    @part_id INT
AS
BEGIN
    INSERT INTO Fund_Supports_Mobility (fund_id, part_id)
    VALUES (@fund_id, @part_id);
    
    SELECT 'Funding linked to mobility successfully' AS Message;
END;
GO

CREATE FUNCTION GetOpportunityFillRates ()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        o.opp_id AS opportunity,
        o.type,
        o.capacity,
        (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_applications,
        ((SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') * 100.0 / NULLIF(o.capacity, 0)) AS fill_percentage
    FROM Opportunity o
    WHERE o.status = 'Open'
);
GO

CREATE FUNCTION GetApplicationStatsByType ()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        o.type AS opportunity_type,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Pending') AS pending_applications,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Accepted') AS accepted_applications,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Rejected') AS rejected_applications
    FROM Opportunity o
    GROUP BY o.type
);
GO

CREATE PROCEDURE NotifyUpcomingDeadlines
    @days_ahead INT
AS
BEGIN
    DECLARE @count INT;
    
    SELECT @count = COUNT(DISTINCT s.person_id)
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open'
      AND NOT EXISTS (
          SELECT 1
          FROM Application a
          WHERE a.student_id = s.person_id
            AND a.opp_id = o.opp_id
      );

    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    SELECT 
        'Opportunity closing soon', 
        CURRENT_TIMESTAMP, 
        'Reminder', 
        'High', 
        'Unread', 
        s.person_id
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open'
      AND NOT EXISTS (
          SELECT 1
          FROM Application a
          WHERE a.student_id = s.person_id
            AND a.opp_id = o.opp_id
      );
      
    SELECT CAST(@count AS VARCHAR(20)) + ' notifications sent' AS Message;
END;
GO 

CREATE PROCEDURE DeclareResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    INSERT INTO GIU_Interest (academic_id, area_id)
    VALUES (@academic_id,@area_id)
    PRINT 'Research interest declared successfully.';
END;
GO

CREATE PROCEDURE RemoveResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    DELETE FROM GIU_Interest
    WHERE academic_id = @academic_id AND area_id = @area_id;
    PRINT 'Research interest removed successfully.';

END;
GO

CREATE FUNCTION ViewSupervisedTopics (@supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS Topic,P.full_name AS Co_Supervisor, O.capacity AS Capacity,
    (SELECT COUNT(app_id) FROM Application A WHERE A.opp_id = O.opp_id) AS NumberOfApplications,
    (SELECT COUNT(app_id) FROM Application A WHERE A.opp_id = O.opp_id AND A.status = 'Accepted') AS AcceptedStudents

    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person P ON TT.co_supervisor_id = P.person_id
    WHERE TT.supervisor_id = @supervisor_id
);
GO


CREATE FUNCTION FindPartnerCollaborators (@academic_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS PartnerProfessor, U.name AS PartnerUniversity, COUNT(GI.area_id) AS SharedResearchAreas
    FROM GIU_Interest GI
    INNER JOIN PP_Interest PPI ON GI.area_id = PPI.area_id
    INNER JOIN Partner_Professor PP ON PPI.partner_prof_id = PP.person_id
    INNER JOIN Person P ON PP.person_id = P.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    INNER JOIN University U ON PD.partner_uni_id = U.uni_id
    WHERE GI.academic_id = @academic_id
    GROUP BY PP.person_id, P.full_name, U.name
);
GO

CREATE FUNCTION FindCoSupervisors (@opp_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647) P.full_name AS PartnerProfessor, COUNT(TA.area_id) AS SharedAreasCount
    FROM Thesis_Area TA
    INNER JOIN PP_Interest PPI on TA.area_id = PPI.area_id
    INNER JOIN Partner_Professor PP ON PPI.partner_prof_id = PP.person_id
    INNER JOIN Person P ON PP.person_id = P.person_id
    WHERE TA.opp_id = @opp_id
    GROUP BY PP.person_id, P.full_name
    ORDER BY SharedAreasCount DESC
);
GO


CREATE FUNCTION ViewTopicApplicants (@opp_id int)
RETURNS TABLE
AS
RETURN (
    SELECT P.full_name AS Applicant, PR.name AS Program, S.gpa AS gpa, S.language_level AS LanguageLevel, A.status AS ApplicationStatus,
    (SELECT COUNT(OS.skill_id) FROM Opp_Skill OS INNER JOIN Student_Skill SS ON OS.skill_id = SS.skill_id
    WHERE OS.opp_id = @opp_id AND SS.student_id = S.person_id) AS MatchedSkills

    FROM Person P
    INNER JOIN Student S ON P.person_id = S.person_id
    INNER JOIN Application A ON A.student_id = S.person_id
    INNER JOIN Program PR ON PR.program_id = S.program_id
    WHERE A.opp_id = @opp_id
);
GO


CREATE FUNCTION CheckEligibility (@student_id int, @opp_id int)
RETURNS bit
AS
BEGIN
    DECLARE @is_eligible bit = 1;
    DECLARE @student_program int;
    SELECT @student_program = program_id FROM Student WHERE person_id = @student_id;

    IF NOT EXISTS (
    SELECT 1 FROM Opp_Eligible_Program
    WHERE opp_id = @opp_id AND program_id = @student_program
    )
    BEGIN
        SET @is_eligible = 0;
    END

    IF EXISTS (
    SELECT course_id FROM Opp_Prereq_Course WHERE opp_id = @opp_id
    EXCEPT
    SELECT course_id FROM Completed_Course WHERE student_id = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END


    IF EXISTS (
    SELECT skill_id FROM Opp_Skill WHERE opp_id = @opp_id
    EXCEPT
    SELECT skill_id FROM Student_Skill WHERE student_id = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END

    RETURN @is_eligible;

END;
GO


CREATE PROCEDURE EvaluateInterview
    @interview_id int,
    @outcome varchar(50),
    @notes varchar(500)
AS
BEGIN
    UPDATE Interview
    SET outcome = @outcome,notes = @notes
    WHERE interview_id = @interview_id;
    PRINT 'Interview evaluated and updated successfully.';
END;
GO


CREATE PROCEDURE CreateResearchProject
(@title varchar(200), @description varchar(1000), @start_date date, @end_date date,
@res_agreement_id int, @academic_id int)

AS
BEGIN

    INSERT INTO Research_Project (title,description,start_date,end_date, res_agreement_id,status)
    VALUES (@title, @description, @start_date, @end_date,@res_agreement_id,'Active')

    DECLARE @new_project_id INT;
    SET @new_project_id = SCOPE_IDENTITY();

    INSERT INTO GIU_Participates (project_id, academic_id, role)
    VALUES (@new_project_id, @academic_id, 'Principal Investigator')

    PRINT 'Project created successfully with ID: ' + CAST(@new_project_id AS varchar(10));
END;
GO


CREATE PROCEDURE AddProjectArea
    @project_id int,
    @area_id int

AS
BEGIN
    INSERT INTO Project_Area (project_id, area_id)
    VALUES (@project_id,@area_id)

    PRINT 'Research Area is Added Successfully';

END;
GO

CREATE PROCEDURE AddGIUParticipant
     @academic_id int,
     @project_id int,
     @role varchar(50)
AS
BEGIN
    INSERT INTO GIU_Participates (academic_id, project_id, role)
    VALUES (@academic_id,@project_id,@role)

    PRINT 'GIU Participant is Added Successfully';

END;
GO


CREATE PROCEDURE AddProjectDeadline
    @project_id int,
    @deadline date

AS
BEGIN

    INSERT INTO Project_Deadline (project_id, deadline)
    VALUES (@project_id, @deadline)

    PRINT 'Project Deadline is Added Successfully';

END;
GO


CREATE PROCEDURE RecordResearchOutput
    @project_id int,
    @type varchar(30),
    @title varchar(200),
    @date date,
    @reference varchar(200),
    @status varchar(30)

AS
BEGIN

    INSERT INTO Research_Output (project_id, [type], title, [date], reference, [status])
    VALUES (@project_id, @type, @title, @date, @reference, @status)

    DECLARE @new_output_id INT;
    SET @new_output_id = SCOPE_IDENTITY();

    PRINT 'Research Output Recorded successfully with output_id: ' + CAST(@new_output_id AS VARCHAR(10));
END;
GO


CREATE PROCEDURE LinkProjectToFunding
    @project_id int,
    @fund_id int

AS
BEGIN

    INSERT INTO Project_Targets_Fund (project_id,fund_id)
    VALUES (@project_id, @fund_id)

    PRINT 'Project is linked to Funding Successfully';

END;
GO


CREATE FUNCTION ViewProjectOutputs (@project_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
    output_id,[type],title,[date],reference,[status],project_id
    FROM Research_Output
    WHERE project_id = @project_id
    ORDER BY [date]
    
);
GO

CREATE FUNCTION GetMyProjectDeadlines (@academic_id int, @days_ahead int)
RETURNS TABLE
AS
RETURN
(
   SELECT R.title AS project,
   P.deadline as deadline,
   DATEDIFF(day, GETDATE(), P.deadline) AS days_remaining

   FROM Research_Project R
   INNER JOIN GIU_Participates G ON R.project_id = G.project_id
   INNER JOIN Project_Deadline P ON P.project_id = G.project_id
   WHERE G.academic_id = @academic_id
   AND DATEDIFF(day, GETDATE(), P.deadline) BETWEEN 0 AND @days_ahead
);
GO


CREATE FUNCTION dbo.ViewMyCoordinatedVisits (@coordinator_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        PV.visit_id,
        P.full_name AS visiting_professor,
        PV.start_date,
        PV.end_date,
        PV.[status] AS [Status],
        (SELECT COUNT(seq_no) FROM dbo.Agenda_Item WHERE visit_id = PV.visit_id) AS NumberOfAgendaItems
    FROM dbo.Person P
    INNER JOIN dbo.Professor_Visit PV ON PV.partner_prof_id = P.person_id
    WHERE PV.coordinator_id = @coordinator_id
);
GO



CREATE PROCEDURE DeclarePartnerInterest
    @partner_prof_id int, @area_id int
AS
BEGIN
    INSERT INTO PP_Interest (partner_prof_id, area_id)
    VALUES (@partner_prof_id, @area_id);

    PRINT 'Research interest declared successfully.';
END;
GO

CREATE FUNCTION FindGIUCollaborators (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.full_name AS GIUAcademic,
        D.[name] AS Department,
        COUNT(GA_RA.area_id) AS SharedResearchAreas
    FROM PP_Interest PP_RA
    INNER JOIN GIU_Interest GA_RA ON PP_RA.area_id = GA_RA.area_id
    INNER JOIN GIU_Academic GA ON GA_RA.academic_id = GA.person_id
    INNER JOIN Person P ON GA.person_id = P.person_id
    INNER JOIN Department D ON GA.dept_id = D.dept_id
    WHERE PP_RA.partner_prof_id = @partner_prof_id
    GROUP BY GA.person_id, P.full_name, D.name
);
GO

CREATE PROCEDURE AcceptCoSupervision
    @opp_id int, @co_supervisor_id int
AS
BEGIN
    UPDATE Thesis_Topic
    SET co_supervisor_id = @co_supervisor_id
    WHERE opp_id = @opp_id;
    PRINT 'Accepted co-supervision successfully.';
END;
GO

CREATE FUNCTION ViewCoSupervisedTopics (@co_supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS topic, P1.full_name AS GIU_supervisor, P2.full_name AS accepted_student
    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    INNER JOIN Person P1 ON TT.supervisor_id = P1.person_id
    LEFT JOIN Application A ON TT.opp_id = A.opp_id AND A.[status] = 'Accepted'
    LEFT JOIN Person P2 ON A.student_id = P2.person_id
    WHERE TT.co_supervisor_id = @co_supervisor_id
);
GO

CREATE PROCEDURE dbo.RequestVisit
    @partner_prof_id int,
    @agreement_id int,
    @host_faculty_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50003, 'Visit start date cannot be in the past. Choose today or a future date.', 1;

    DECLARE @coord_id int, @ag_status varchar(30), @ag_uni_id int;
    SELECT @coord_id = coordinator_id, @ag_status = status, @ag_uni_id = partner_uni_id
    FROM dbo.Cooperation_Agreement
    WHERE agreement_id = @agreement_id;

    IF @coord_id IS NULL OR @ag_uni_id IS NULL
        THROW 50003, 'Selected cooperation agreement does not exist. Choose a valid agreement.', 1;

    IF @ag_status <> 'Active'
        THROW 50003, 'Visit requests can only be submitted under an Active agreement.', 1;

    DECLARE @prof_uni_id int;
    SELECT @prof_uni_id = PD.partner_uni_id
    FROM dbo.Partner_Professor PP
    INNER JOIN dbo.Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PP.person_id = @partner_prof_id;

    IF @prof_uni_id IS NULL OR @prof_uni_id <> @ag_uni_id
        THROW 50003, 'You can only request a visit under an agreement belonging to your own partner university.', 1;

    INSERT INTO dbo.Professor_Visit (start_date, end_date, status, purpose, host_faculty_id, coordinator_id, partner_prof_id, agreement_id)
    VALUES (@start_date, @end_date, 'Pending', @purpose, @host_faculty_id, @coord_id, @partner_prof_id, @agreement_id);
END;
GO

CREATE FUNCTION ViewVisitAgenda (@visit_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647) *
    FROM Agenda_Item
    WHERE visit_id = @visit_id
    ORDER BY seq_no
    
);
GO

CREATE PROCEDURE JoinResearchProject
    @partner_prof_id int, @project_id int, @role varchar(50)
AS
BEGIN
    INSERT INTO PP_Participates (project_id, partner_prof_id, role)
    VALUES (@project_id, @partner_prof_id, @role);
    PRINT 'Joined research project successfully.';
END;
GO


CREATE FUNCTION ViewMyResearchProjects (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT RP.title AS project, RP_PP.[role] AS my_role, RP.[status] AS project_status, RA.[name] AS research_area,
    (SELECT COUNT(output_id) FROM Research_Output WHERE project_id = RP.project_id) AS number_of_outputs

    FROM Research_Project RP
    INNER JOIN PP_Participates RP_PP ON RP.project_id = RP_PP.project_id
    LEFT JOIN Project_Area RP_RA ON RP.project_id = RP_RA.project_id
    LEFT JOIN Research_Area RA ON RP_RA.area_id = RA.area_id
    WHERE RP_PP.partner_prof_id = @partner_prof_id
);
GO


CREATE FUNCTION ViewMyUniversityPrograms(@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT PD2.[name] AS department, PP.[name] AS program, PP.degree_level AS degree_level, F.name AS fields
    FROM Partner_Professor PProf
    INNER JOIN Partner_Department PD ON PProf.pdept_id = PD.pdept_id
    INNER JOIN Partner_Department PD2 ON PD.partner_uni_id = PD2.partner_uni_id
    INNER JOIN Partner_Program PP ON PD2.pdept_id = PP.pdept_id
    LEFT JOIN Partner_Program_Field PPF ON PP.pprog_id = PPF.pprog_id
    LEFT JOIN Field F ON PPF.field_id = F.field_id
    WHERE PProf.person_id = @partner_prof_id
);
GO


CREATE PROCEDURE UpdateCompanyProfile
    @person_id int,
    @company_name varchar(150),
    @sector varchar(100),
    @position varchar(100),
    @location varchar(100)

AS
BEGIN
    UPDATE Company_Rep
    SET company_name = @company_name, sector = @sector, position = @position, location = @location
    WHERE person_id = @person_id

    PRINT 'Company Details are Updated Successfully.';
END;
GO

CREATE PROCEDURE OfferPlacement
    @opp_id int,
    @offered_by_rep_id int

AS
BEGIN
    UPDATE Opportunity
    SET offered_by_rep_id = @offered_by_rep_id
    WHERE opp_id = @opp_id

    PRINT 'Existing Opportunity is offered Successfully';
END;
GO


CREATE FUNCTION ViewMyPlacements (@offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS opportunity, O.[status] AS [Status], O.capacity AS Capacity,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = O.opp_id) AS applications,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = O.opp_id AND [status] = 'Accepted') AS accepted_students

    FROM Opportunity O

    WHERE O.offered_by_rep_id = @offered_by_rep_id
);
GO


CREATE FUNCTION ViewPlacementApplicants (@opp_id int, @offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS applicant, Pr.[name] AS program, S.gpa, Sk.[name] AS skill, A.[status] AS application_status
    FROM Application A
    INNER JOIN Opportunity O ON A.opp_id = O.opp_id
    INNER JOIN Student S ON A.student_id = S.person_id
    INNER JOIN Person P ON S.person_id = P.person_id
    INNER JOIN Program Pr ON S.program_id = Pr.program_id
    LEFT JOIN Student_Skill SS ON S.person_id = SS.student_id
    LEFT JOIN Skill Sk ON SS.skill_id = Sk.skill_id
    WHERE A.opp_id = @opp_id AND O.offered_by_rep_id = @offered_by_rep_id
);
GO

CREATE FUNCTION GetSkillMatch (@student_id int, @opp_id int)
RETURNS decimal(5,2)
AS
BEGIN

    DECLARE @TotalRequired DECIMAL(5,2);
    DECLARE @StudentHas DECIMAL(5,2);
    DECLARE @MatchPercentage DECIMAL(5,2);

    SELECT @TotalRequired = COUNT(skill_id)
    FROM Opp_Skill
    WHERE opp_id = @opp_id;

    SELECT @StudentHas = COUNT(OS.skill_id)
    FROM Opp_Skill OS
    INNER JOIN Student_Skill SS ON OS.skill_id = SS.skill_id
    WHERE OS.opp_id = @opp_id AND SS.student_id = @student_id;

    IF @TotalRequired = 0
        SET @MatchPercentage = 0.00;
    ELSE
        SET @MatchPercentage = (@StudentHas / @TotalRequired) * 100.00;

    RETURN @MatchPercentage;

END;
GO

CREATE PROCEDURE ClosePlacement
    @opp_id int,
    @offered_by_rep_id int
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND offered_by_rep_id = @offered_by_rep_id)
    BEGIN
        UPDATE Opportunity
        SET [status] = 'Closed'
        WHERE opp_id = @opp_id;
        PRINT 'Placement closed successfully.';
    END
    ELSE
    BEGIN
        PRINT 'Error: Placement not found or you do not have permission to close it.';
    END
END;
GO

CREATE PROCEDURE SubmitThesisTopic
    @provider_id int,
    @title varchar(200),
    @description varchar(1000),
    @app_open_date date,
    @app_close_date date,
    @capacity int,
    @location_mode varchar(30),
    @agreement_id int,
    @expected_outcomes varchar(500),
    @funding_info varchar(300),
    @travel_info varchar(300),
    @accommodation_info varchar(300),
    @supervisor_id int,
    @co_supervisor_id int
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Thesis', 'Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        INSERT INTO Thesis_Topic (opp_id, expected_outcomes, funding_info, travel_info, accommodation_info, supervisor_id, co_supervisor_id, provider_id)
        VALUES (@new_opp_id, @expected_outcomes, @funding_info, @travel_info, @accommodation_info, @supervisor_id, @co_supervisor_id, @provider_id);

        COMMIT TRANSACTION;

        PRINT 'Thesis Topic submitted successfully with Opp ID: ' + CAST(@new_opp_id AS VARCHAR(10));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO


CREATE PROCEDURE AddThesisArea
    @opp_id int,
    @area_id int
AS
BEGIN
    INSERT INTO Thesis_Area (opp_id, area_id)
    VALUES (@opp_id, @area_id)
    PRINT 'Thesis Area added successfully';
END;
GO



CREATE PROCEDURE UpdateThesisTopic
    @opp_id int,
    @description varchar(1000),
    @capacity int,
    @app_close_date date
AS
BEGIN
    UPDATE Opportunity
    SET description = @description, capacity = @capacity, app_close_date = @app_close_date
    WHERE opp_id = @opp_id
    PRINT 'Thesis Topic is updated successfully';
END;
GO

CREATE FUNCTION dbo.ViewMySubmittedTopics (@provider_id int)
RETURNS TABLE
AS
RETURN
(
    -- opp_id added (corrected missing output) so the web app can navigate/manage the topic.
    SELECT O.opp_id, O.title AS topic, O.[status] AS [status], P1.full_name AS supervisor, P2.full_name AS co_supervisor,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = TT.opp_id) AS applications,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = TT.opp_id AND [status] = 'Accepted') AS accepted_students

    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person P1 ON TT.supervisor_id = P1.person_id
    LEFT JOIN Person P2 ON TT.co_supervisor_id = P2.person_id
    WHERE TT.provider_id = @provider_id
);
GO


CREATE FUNCTION ViewTopicsWithoutCoSupervisor ()
RETURNS TABLE
AS
RETURN
(
    SELECT  O.title AS topic, Provider.full_name AS provider, Supervisor.full_name AS supervisor, RA.[name] AS research_area
    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person Provider ON TT.provider_id = Provider.person_id
    LEFT JOIN Person Supervisor ON TT.supervisor_id = Supervisor.person_id
    LEFT JOIN Thesis_Area TA ON TT.opp_id = TA.opp_id
    LEFT JOIN Research_Area RA ON TA.area_id = RA.area_id
    WHERE TT.co_supervisor_id IS NULL
);
GO


CREATE FUNCTION ViewMyProfile (@person_id INT)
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

CREATE FUNCTION ViewMyFields (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT f.name, f.description
    FROM Student
    Inner Join Program_Field ON Student.program_id = Program_Field.program_id
    Inner Join Field f ON Program_Field.field_id = f.field_id
    WHERE Student.person_id = @person_id
);
GO

CREATE PROCEDURE UpdateStudentProfile
    @person_id int,
    @current_semester int,
    @language_level varchar(30),
    @cv varchar(300)
AS
BEGIN
    -- No SET NOCOUNT ON here: the web app also checks the row count of the UPDATE.
    IF @current_semester IS NULL OR @language_level IS NULL
        THROW 50003, 'Current semester and language level are required.', 1;

    IF @current_semester NOT BETWEEN 1 AND 20
        THROW 50003, 'Current semester must be between 1 and 20.', 1;

    IF @language_level NOT IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')
        THROW 50003, 'Language level is not allowed.', 1;

    UPDATE Student
    SET current_semester = @current_semester,
        language_level = @language_level,
        cv = @cv
    WHERE person_id = @person_id;

    -- No student with that id: say so instead of printing success.
    IF @@ROWCOUNT = 0
        THROW 50004, 'No student record was found for that person.', 1;

    PRINT 'Student profile updated successfully.';
END;
GO


CREATE PROCEDURE AddInterest
    @person_id int,
    @interest varchar(100)
AS
BEGIN
INSERT INTO Student_Interest (person_id, interest) VALUES (@person_id, @interest);
PRINT 'Interest added successfully.';
END;
GO

CREATE PROCEDURE AddCompletedCourse
    @student_id int,
    @course_id int
AS
BEGIN
    IF @student_id IS NULL OR @course_id IS NULL
        THROW 50003, 'Student and course are required.', 1;

    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50004, 'No student record was found for that person.', 1;

    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50003, 'The selected course does not exist.', 1;

    IF EXISTS (SELECT 1 FROM Completed_Course WHERE student_id = @student_id AND course_id = @course_id)
        THROW 50002, 'This course is already recorded as completed.', 1;

    INSERT INTO Completed_Course (student_id, course_id) VALUES (@student_id, @course_id);
PRINT 'Completed course added successfully.';
END;
GO

CREATE PROCEDURE AddMySkill
    @student_id int,
    @skill_id int
AS
BEGIN
    IF @student_id IS NULL OR @skill_id IS NULL
        THROW 50003, 'Student and skill are required.', 1;

    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50004, 'No student record was found for that person.', 1;

    IF NOT EXISTS (SELECT 1 FROM Skill WHERE skill_id = @skill_id)
        THROW 50003, 'The selected skill does not exist.', 1;

    IF EXISTS (SELECT 1 FROM Student_Skill WHERE student_id = @student_id AND skill_id = @skill_id)
        THROW 50002, 'This skill is already recorded for the student.', 1;

    INSERT INTO Student_Skill (student_id, skill_id) VALUES (@student_id, @skill_id);
PRINT 'Skill added successfully.';
END;
GO

CREATE FUNCTION dbo.BrowseOpenOpportunities (@type varchar(30))
RETURNS TABLE
AS
RETURN
(
    -- opp_id added so the web app can navigate to details/apply (corrected missing output).
    -- @type IS NULL returns all OPEN opportunity types (student browse).
    -- @type = '__ALL__' returns all opportunities regardless of status/type (management listing; corrected extension).
    SELECT o.opp_id, o.title, o.location_mode, o.type, o.status, o.app_open_date, o.app_close_date,
           o.capacity - (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS remaining_capacity
    FROM Opportunity o
    WHERE
        (@type = '__ALL__')
        OR (
            (@type IS NULL OR o.type = @type)
            AND o.status = 'Open'
            AND o.app_open_date IS NOT NULL
            AND o.app_close_date IS NOT NULL
            AND CAST(GETDATE() AS date) >= o.app_open_date
            AND CAST(GETDATE() AS date) <= o.app_close_date
        )
);
GO


CREATE FUNCTION ViewOpportunityDetails (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    -- NOTE: field_name / program_name / prerequisite_course / skill_name / language_req
    -- are comma-separated lists (via STRING_AGG), not single values. The previous version
    -- LEFT JOINed five independent one-to-many tables directly onto Opportunity, which
    -- cross-multiplied them (e.g. 3 eligible programs x 2 skills = 6 duplicate rows for a
    -- single opportunity, with false pairings between unrelated attributes). Aggregating
    -- each list in its own correlated subquery keeps this to one row per opportunity.
    SELECT o.*,
           sp.duration AS short_duration,
           sp.location AS short_location,
           sp.hosting_arrangements,
           sp.host_uni_id AS short_host_uni_id,
           mp.mobility_type,
           mp.duration AS mobility_duration,
           mp.sending_uni_id,
           mp.host_uni_id AS mobility_host_uni_id,
           tp.expected_outcomes,
           tp.funding_info,
           tp.travel_info,
           tp.accommodation_info,
           tp.provider_id,
           tp.supervisor_id,
           tp.co_supervisor_id,
           (SELECT STRING_AGG(f.name, ', ') FROM Opp_Field ofl JOIN Field f ON ofl.field_id = f.field_id WHERE ofl.opp_id = o.opp_id) AS field_name,
           (SELECT STRING_AGG(p.name, ', ') FROM Opp_Eligible_Program oep JOIN Program p ON oep.program_id = p.program_id WHERE oep.opp_id = o.opp_id) AS program_name,
           (SELECT STRING_AGG(c.title, ', ') FROM Opp_Prereq_Course opc JOIN Course c ON opc.course_id = c.course_id WHERE opc.opp_id = o.opp_id) AS prerequisite_course,
           (SELECT STRING_AGG(s.name, ', ') FROM Opp_Skill os JOIN Skill s ON os.skill_id = s.skill_id WHERE os.opp_id = o.opp_id) AS skill_name,
           (SELECT STRING_AGG(olr.language_req, ', ') FROM Opp_Language_Req olr WHERE olr.opp_id = o.opp_id) AS language_req
    FROM Opportunity o
    LEFT JOIN Short_Program sp ON o.opp_id = sp.opp_id
    LEFT JOIN Mobility_Program mp ON o.opp_id = mp.opp_id
    LEFT JOIN Thesis_Topic tp ON o.opp_id = tp.opp_id
    WHERE o.opp_id = @opp_id
);
GO

CREATE FUNCTION ViewEligibleOpportunities (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.*
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND o.app_open_date IS NOT NULL
      AND o.app_close_date IS NOT NULL
      AND CAST(GETDATE() AS date) >= o.app_open_date
      AND CAST(GETDATE() AS date) <= o.app_close_date
      AND o.opp_id IN (SELECT opp_id
                       FROM Opp_Eligible_Program
                       WHERE program_id = (SELECT program_id
                                           FROM Student
                                           WHERE person_id = @student_id))
      AND o.opp_id NOT IN (SELECT opp_id
                           FROM Opp_Prereq_Course
                           WHERE course_id NOT IN (SELECT course_id
                                                   FROM Completed_Course
                                                   WHERE student_id = @student_id))
      AND o.opp_id NOT IN (SELECT opp_id
                           FROM Opp_Skill
                           WHERE skill_id NOT IN (SELECT skill_id
                                                  FROM Student_Skill
                                                  WHERE student_id = @student_id))
);
GO

CREATE FUNCTION ViewMissingRequirements (@student_id INT, @opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT
        opc.opp_id,
        opc.course_id AS requirement_id,
        'Course' AS requirement_type
    FROM Opp_Prereq_Course opc
    LEFT JOIN Completed_Course cc
        ON opc.course_id = cc.course_id
        AND cc.student_id = @student_id
    WHERE opc.opp_id = @opp_id
      AND cc.course_id IS NULL

    UNION ALL

    SELECT
        os.opp_id,
        os.skill_id AS requirement_id,
        'Skill' AS requirement_type
    FROM Opp_Skill os
    LEFT JOIN Student_Skill ss
        ON os.skill_id = ss.skill_id
        AND ss.student_id = @student_id
    WHERE os.opp_id = @opp_id
      AND ss.skill_id IS NULL
);
GO



CREATE FUNCTION RecommendThesisTopics
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        tp.opp_id,
        o.title,

        (
            SELECT COUNT(DISTINCT ra.field_id)
            FROM Thesis_Area ta
            INNER JOIN Research_Area ra
                ON ta.area_id = ra.area_id
            INNER JOIN Program_Field pf
                ON ra.field_id = pf.field_id
            INNER JOIN Student s
                ON pf.program_id = s.program_id
            WHERE ta.opp_id = o.opp_id
              AND s.person_id = @student_id
        )
        +
        (
            SELECT COUNT(*)
            FROM Opp_Skill os
            INNER JOIN Student_Skill ss
                ON os.skill_id = ss.skill_id
            WHERE os.opp_id = o.opp_id
              AND ss.student_id = @student_id
        ) AS match_score

    FROM Opportunity o
    INNER JOIN Thesis_Topic tp
        ON o.opp_id = tp.opp_id

    WHERE o.status = 'Open'

    ORDER BY match_score DESC
    
);
GO


CREATE PROCEDURE dbo.SubmitApplication
    @student_id INT, @opp_id INT, @info VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM Opportunity
        WHERE opp_id = @opp_id
          AND status = 'Open'
          AND app_open_date IS NOT NULL
          AND app_close_date IS NOT NULL
          AND CAST(GETDATE() AS date) >= app_open_date
          AND CAST(GETDATE() AS date) <= app_close_date
    )
    BEGIN
        SELECT CAST(0 AS bit) AS Success,
               'Cannot submit application. The opportunity is not open for applications at this time (check its status and application period).' AS Message;
    END
    ELSE IF (SELECT COUNT(*) FROM Application WHERE student_id = @student_id AND opp_id = @opp_id) > 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You have already applied for this opportunity.' AS Message;
    END
    ELSE IF @opp_id NOT IN (SELECT opp_id FROM dbo.ViewEligibleOpportunities(@student_id))
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You are not eligible for this opportunity. Check the opportunity requirements (program, prerequisite courses, and skills).' AS Message;
    END
    ELSE
    BEGIN
        INSERT INTO Application (student_id, opp_id, app_date, status, info)
        VALUES (@student_id, @opp_id, GETDATE(), 'Pending', @info);
        SELECT CAST(1 AS bit) AS Success, 'Application submitted successfully.' AS Message;
    END
END;
GO

CREATE PROCEDURE UploadApplicationDocument
    @app_id int, @doc_type varchar(50), @file_ref varchar(300)
AS
BEGIN
    INSERT INTO Application_Document (app_id, doc_type, file_ref, upload_date)
    VALUES (@app_id, @doc_type, @file_ref, GETDATE());
    PRINT 'Application document uploaded successfully.';
END;
GO

CREATE PROCEDURE dbo.WithdrawApplication
    @app_id INT, @student_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF (SELECT COUNT(*) FROM Application
        WHERE app_id = @app_id AND student_id = @student_id AND status = 'Pending') = 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot withdraw application. It was not found or is no longer pending.' AS Message;
    END
    ELSE
    BEGIN
        UPDATE Application
        SET status = 'Withdrawn'
        WHERE app_id = @app_id AND student_id = @student_id;
        SELECT CAST(1 AS bit) AS Success, 'Application withdrawn successfully.' AS Message;
    END
END;
GO

CREATE FUNCTION dbo.ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    -- opp_id added (corrected missing output) so the web app can link/check applications by opportunity.
    SELECT a.app_id, a.opp_id, o.title, o.type, a.app_date, a.status, a.decision_date,
           (SELECT MIN(DATEADD(second,
                               DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                               CAST(i.[date] AS datetime)))
            FROM Interview i
            WHERE i.app_id = a.app_id
              AND DATEADD(second,
                          DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                          CAST(i.[date] AS datetime)) >= GETDATE()) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);
GO

CREATE FUNCTION ViewMyInterviews (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, i.[date], i.[time], i.location_mode, i.outcome
    FROM Interview i INNER JOIN Application a ON i.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);
GO

CREATE FUNCTION HasAcceptedThesis (@student_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @result BIT;

    IF EXISTS (SELECT *
               FROM Application a
               INNER JOIN Thesis_Topic tp ON a.opp_id = tp.opp_id
               WHERE a.student_id = @student_id AND a.status = 'Accepted')
        SET @result = 1;
    ELSE
        SET @result = 0;

    RETURN @result;
END;
GO

CREATE FUNCTION ViewMyParticipations (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, p.start_date, p.end_date, p.status, 'Mobility' AS type
    FROM Mobility m INNER JOIN Participation p ON m.part_id = p.part_id
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
    UNION ALL
    SELECT o.title, p.start_date, p.end_date, p.status, 'Short Program' AS type
    FROM Program_Participation pp INNER JOIN Participation p ON pp.part_id = p.part_id
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
    UNION ALL
    SELECT o.title, p.start_date, p.end_date, p.status, 'Thesis' AS type
    FROM Participation p
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
      AND o.type = 'Thesis'
      AND NOT EXISTS (SELECT 1 FROM Mobility m WHERE m.part_id = p.part_id)
      AND NOT EXISTS (SELECT 1 FROM Program_Participation pp WHERE pp.part_id = p.part_id)
);
GO


CREATE FUNCTION ViewMyCourseEquivalencies
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        CE.host_course_title AS HostCourse,
        CE.host_credits AS HostCredits,
        C.title AS GIUCourse,
        CE.transferred_credits AS TransferredCredits,
        CE.approval_status AS ApprovalStatus
    FROM Application A
    INNER JOIN Participation P
        ON A.app_id = P.app_id
    INNER JOIN Mobility M
        ON P.part_id = M.part_id
    INNER JOIN Course_Equivalency CE
        ON M.part_id = CE.part_id
    INNER JOIN Course C
        ON CE.giu_course_id = C.course_id
    WHERE A.student_id = @student_id
);
GO

CREATE FUNCTION BrowseFunding
(
    @type VARCHAR(30)
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        fund_id,
        name,
        agency,
        type,
        amount,
        deadline,
        eligibility_conditions,
        status
    FROM Funding_Opportunity
    WHERE type = @type
      AND status = 'Open'
    ORDER BY deadline
    
);
GO

CREATE PROCEDURE NotifyApplicationStatus
    @app_id INT
AS
BEGIN
    DECLARE @student_id INT;
    DECLARE @status VARCHAR(30);
    DECLARE @message VARCHAR(255);

    SELECT
        @student_id = student_id,
        @status = status
    FROM Application
    WHERE app_id = @app_id;

    IF @student_id IS NULL
    BEGIN
        PRINT 'Application not found';
        RETURN;
    END;

    SET @message = 'Your application status is now: ' + @status;

    INSERT INTO Notification
    (
        [message],
        timestamp,
        category,
        urgency,
        read_status,
        recipient_id
    )
    VALUES
    (
        @message,
        GETDATE(),
        'Application',
        'Medium',
        'Unread',
        @student_id
    );

    SELECT @message AS NotificationMessage;
END;
GO

CREATE FUNCTION ViewMyNotifications
(
    @recipient_id INT,
    @unread_only BIT
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        notif_id,
        [message],
        [timestamp],
        category,
        urgency,
        read_status
    FROM Notification
    WHERE recipient_id = @recipient_id
      AND (@unread_only = 0 OR read_status = 'Unread')
    ORDER BY [timestamp]
    
);
GO

CREATE FUNCTION GetUnreadCount
(
    @recipient_id INT
)
RETURNS INT
AS
BEGIN
    DECLARE @count INT;

    SELECT @count = COUNT(*)
    FROM Notification
    WHERE recipient_id = @recipient_id
      AND read_status = 'Unread';

    RETURN @count;
END;
GO

CREATE PROCEDURE MarkNotificationRead
    @notif_id INT,
    @recipient_id INT
AS
BEGIN
    UPDATE Notification
    SET read_status = 'Read'
    WHERE notif_id = @notif_id
      AND recipient_id = @recipient_id;

    IF @@ROWCOUNT > 0
        PRINT 'Notification marked as read';
    ELSE
        PRINT 'Notification not found';
END;
GO

CREATE PROCEDURE MarkAllNotificationsRead
    @recipient_id INT
AS
BEGIN
    DECLARE @updated_count INT;

    UPDATE Notification
    SET read_status = 'Read'
    WHERE recipient_id = @recipient_id
      AND read_status = 'Unread';

    SET @updated_count = @@ROWCOUNT;

    SELECT CAST(@updated_count AS VARCHAR(10))
           + ' notifications marked as read' AS Confirmation;
END;
GO
