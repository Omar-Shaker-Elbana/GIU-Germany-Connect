CREATE PROCEDURE AddFaculty(@name varchar(150), @description varchar(500))
AS
BEGIN
    Insert INTO Faculty(name,description) VALUES (@name,@description);
    PRINT 'Faculty Added';
END;

GO

