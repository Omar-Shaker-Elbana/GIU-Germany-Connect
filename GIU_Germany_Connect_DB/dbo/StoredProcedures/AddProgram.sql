CREATE PROCEDURE AddProgram
    @name nvarchar(150),
    @degree_level varchar(30),
    @total_credit_hours int,
    @description nvarchar(500),
    @dept_id int
AS
BEGIN
    SET XACT_ABORT ON;

    -- The columns are VARCHAR: reject text that would silently turn into '?'.
    IF @name COLLATE Latin1_General_BIN2 <> CAST(CAST(@name AS varchar(150)) AS nvarchar(150)) COLLATE Latin1_General_BIN2
       OR @description COLLATE Latin1_General_BIN2 <> CAST(CAST(@description AS varchar(500)) AS nvarchar(500)) COLLATE Latin1_General_BIN2
        THROW 50001, 'The text contains characters this database cannot store. Please use Latin letters only (accented letters such as u-umlaut or e-acute are fine).', 1;

    -- Value rules (the table has no CHECK constraints, so they are enforced here).
    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' OR @dept_id IS NULL
        THROW 50003, 'Program name and department are required.', 1;

    IF @degree_level IS NULL OR @degree_level NOT IN ('Bachelor', 'Master', 'PhD')
       OR @total_credit_hours IS NULL OR @total_credit_hours NOT BETWEEN 1 AND 1000
        THROW 50003, 'Degree level or credit hours are not allowed.', 1;

    BEGIN TRANSACTION;

    -- The table has no UNIQUE constraint, so the duplicate check is locked and done here.
    IF EXISTS (SELECT 1 FROM Program WITH (UPDLOCK, HOLDLOCK) WHERE name = @name AND dept_id = @dept_id)
        THROW 50002, 'This department already has a program with that name.', 1;

    INSERT INTO Program (name, degree_level, total_credit_hours, description, dept_id)
    VALUES (@name, @degree_level, @total_credit_hours, @description, @dept_id);

    COMMIT TRANSACTION;

    PRINT 'Program Created';
END;

GO