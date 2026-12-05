CREATE PROCEDURE ClassifyProgram( @program_id int,@field_id int)
AS
BEGIN
    INSERT INTO Program_Field (program_id, field_id)
    VALUES (@program_id, @field_id);
    
    PRINT 'Program classified successfully.' ;
END;

GO

