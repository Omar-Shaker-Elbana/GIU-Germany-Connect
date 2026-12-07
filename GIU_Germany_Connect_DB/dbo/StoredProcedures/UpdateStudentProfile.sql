
CREATE PROCEDURE UpdateStudentProfile
    @person_id int,
    @current_semester int,
    @language_level varchar(30),
    @cv nvarchar(300)
AS
BEGIN
    -- The column is VARCHAR: reject text that would silently turn into '?'.
    -- (No SET NOCOUNT ON here: the web app also checks the row count of the UPDATE.)
    IF @cv COLLATE Latin1_General_BIN2 <> CAST(CAST(@cv AS varchar(300)) AS nvarchar(300)) COLLATE Latin1_General_BIN2
        THROW 50001, 'The text contains characters this database cannot store. Please use Latin letters only (accented letters such as u-umlaut or e-acute are fine).', 1;

    -- A NULL would silently wipe the stored value.
    IF @current_semester IS NULL OR @language_level IS NULL
        THROW 50003, 'Current semester and language level are required.', 1;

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