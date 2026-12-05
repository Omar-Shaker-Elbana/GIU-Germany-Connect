

CREATE PROCEDURE AddField(@name varchar(100),
    @description varchar(500))
AS
BEGIN
    
    INSERT INTO Field (name, description)
    VALUES (@name, @description);
    
   
    PRINT 'Field added successfully.';
END;

GO

