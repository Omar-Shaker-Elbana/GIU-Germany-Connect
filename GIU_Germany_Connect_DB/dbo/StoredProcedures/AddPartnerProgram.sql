
CREATE PROCEDURE AddPartnerProgram
   ( @name varchar(150),
    @degree_level varchar(30),
    @description varchar(500),
    @pdept_id int,
    @field_id int)
AS
BEGIN
    DECLARE @pprog_id int;
    
    INSERT INTO Partner_Program (name, degree_level, description, pdept_id)
    VALUES (@name, @degree_level, @description, @pdept_id);
    
    SET @pprog_id = SCOPE_IDENTITY();
    
    INSERT INTO Partner_Program_Field (pprog_id, field_id)
    VALUES (@pprog_id, @field_id);
    
   PRINT 'Partner Program added and classified successfully.';
END;

GO

