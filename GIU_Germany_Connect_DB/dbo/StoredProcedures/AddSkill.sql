
CREATE PROCEDURE AddSkill(@name varchar(100),@category varchar(50),@description varchar(500))
AS
BEGIN
    
    INSERT INTO Skill (name, category, description)
    VALUES (@name, @category, @description);
    PRINT 'Skill added successfully.';
END;

GO

