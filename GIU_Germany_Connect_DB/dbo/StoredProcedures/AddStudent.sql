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

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active', @password);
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
