
CREATE PROCEDURE AddSkill(@name varchar(100),@category varchar(50),@description varchar(500))
AS
BEGIN
    
    SET XACT_ABORT ON;

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = ''
        THROW 50003, 'Skill name is required.', 1;

    BEGIN TRANSACTION;

    -- The table has no UNIQUE constraint on name, so the duplicate check is locked and done here.
    IF EXISTS (SELECT 1 FROM Skill WITH (UPDLOCK, HOLDLOCK) WHERE name = @name)
        THROW 50002, 'A skill with that name already exists.', 1;

    INSERT INTO Skill (name, category, description)
    VALUES (@name, @category, @description);

    COMMIT TRANSACTION;

    PRINT 'Skill added successfully.';
END;

GO

