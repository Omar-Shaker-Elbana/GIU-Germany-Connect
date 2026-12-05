
CREATE PROCEDURE RecordCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @host_credits DECIMAL(4,1),
    @transferred_credits DECIMAL(4,1),
    @giu_course_id INT
AS
BEGIN
    INSERT INTO Course_Equivalency (part_id, host_course_title, host_credits, transferred_credits, giu_course_id, approval_status)
    VALUES (@part_id, @host_course_title, @host_credits, @transferred_credits, @giu_course_id, 'Pending');
    
    SELECT 'Course equivalency recorded successfully' AS Message;
END;

GO

