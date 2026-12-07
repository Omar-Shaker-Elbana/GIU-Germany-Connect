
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
    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
    VALUES (@full_name, @email, @phone, 'Active', @password);
    SET @person_id = SCOPE_IDENTITY();

    INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
    VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);

    SELECT CAST(1 AS bit) AS Success, 'Student account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

