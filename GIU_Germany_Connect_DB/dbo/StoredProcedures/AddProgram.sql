CREATE PROCEDURE AddProgram
    @name varchar(150),
    @degree_level varchar(50),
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
