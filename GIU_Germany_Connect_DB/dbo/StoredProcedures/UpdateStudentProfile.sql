
CREATE PROCEDURE UpdateStudentProfile
    @person_id int,
    @current_semester int,
    @language_level varchar(30),
    @cv nvarchar(300)
AS
BEGIN
    -- The column is VARCHAR: reject text that would silently turn into '?'.
    -- (No SET NOCOUNT ON here: the web app reads the row count of the UPDATE.)
    IF @cv COLLATE Latin1_General_BIN2 <> CAST(CAST(@cv AS varchar(300)) AS nvarchar(300)) COLLATE Latin1_General_BIN2
        THROW 50001, 'The text contains characters this database cannot store. Please use Latin letters only (accented letters such as u-umlaut or e-acute are fine).', 1;

    UPDATE Student
    SET current_semester = @current_semester,
        language_level = @language_level,
        cv = @cv
    WHERE person_id = @person_id;
    PRINT 'Student profile updated successfully.';
END;

GO