
CREATE PROCEDURE AddCourse(@code varchar(20),
    @title varchar(150),
    @credit_hours int,
    @level int,
    @program_id int)
AS
BEGIN
    
    INSERT INTO Course (code, title, credit_hours, level, program_id)
    VALUES (@code, @title, @credit_hours, @level, @program_id);
    
   
    PRINT'Course added successfully.';
END;

GO

