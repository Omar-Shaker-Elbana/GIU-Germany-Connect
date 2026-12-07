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
