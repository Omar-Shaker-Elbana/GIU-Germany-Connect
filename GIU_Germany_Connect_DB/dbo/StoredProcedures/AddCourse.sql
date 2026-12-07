
CREATE PROCEDURE AddCourse(@code varchar(20),
    @title nvarchar(150),
    @credit_hours int,
    @level int,
    @program_id int)
AS
BEGIN
    SET XACT_ABORT ON;

    -- The column is VARCHAR: reject text that would silently turn into '?'.
    IF @title COLLATE Latin1_General_BIN2 <> CAST(CAST(@title AS varchar(150)) AS nvarchar(150)) COLLATE Latin1_General_BIN2
        THROW 50001, 'The text contains characters this database cannot store. Please use Latin letters only (accented letters such as u-umlaut or e-acute are fine).', 1;

    -- Every field is required: a course must have a code, a title and belong to a program.
    IF @code IS NULL OR LTRIM(RTRIM(@code)) = ''
       OR @title IS NULL OR LTRIM(RTRIM(@title)) = ''
       OR @credit_hours IS NULL OR @level IS NULL OR @program_id IS NULL
        THROW 50003, 'Code, title, credit hours, level and program are required.', 1;

    -- The table has no CHECK on level, so it is enforced here.
    IF @level NOT BETWEEN 1 AND 10
        THROW 50003, 'Level must be between 1 and 10.', 1;

    INSERT INTO Course (code, title, credit_hours, level, program_id)
    VALUES (@code, @title, @credit_hours, @level, @program_id);

    PRINT'Course added successfully.';
END;

GO