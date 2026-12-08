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
