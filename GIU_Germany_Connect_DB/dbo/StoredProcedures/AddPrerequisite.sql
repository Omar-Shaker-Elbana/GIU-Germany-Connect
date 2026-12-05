
CREATE PROCEDURE AddPrerequisite(@course_id int,
    @prereq_course_id int)
AS
BEGIN
    INSERT INTO Prerequisite (course_id, prereq_course_id)
    VALUES (@course_id, @prereq_course_id);
    
    PRINT 'Prerequisite added successfully.';
END;

GO

