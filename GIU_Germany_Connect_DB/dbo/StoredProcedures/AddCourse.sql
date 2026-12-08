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
