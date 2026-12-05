
CREATE PROCEDURE DecideCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @approval_status VARCHAR(30)
AS
BEGIN
    UPDATE Course_Equivalency
    SET approval_status = @approval_status
    WHERE part_id = @part_id AND host_course_title = @host_course_title;
    
    SELECT 'Course equivalency decision recorded successfully' AS Message;
END;

GO

