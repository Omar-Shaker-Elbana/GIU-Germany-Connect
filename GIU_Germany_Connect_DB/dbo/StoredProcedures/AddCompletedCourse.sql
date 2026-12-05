
CREATE PROCEDURE AddCompletedCourse
    @student_id int,
    @course_id int
AS
BEGIN
INSERT INTO Completed_Course (student_id, course_id) VALUES (@student_id, @course_id);
PRINT 'Completed course added successfully.';
END;

GO

