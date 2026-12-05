
CREATE PROCEDURE AddResearchArea (@name varchar(150),@description varchar(500),@field_id int)
AS
BEGIN
    
    INSERT INTO Research_Area (name, description, field_id)
    VALUES (@name, @description, @field_id);
    PRINT 'Research Area added successfully.';
END;

GO

