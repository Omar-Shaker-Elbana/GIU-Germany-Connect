
CREATE PROCEDURE AddCompletedCourse
    @student_id int,
    @course_id int
AS
BEGIN
    IF @student_id IS NULL OR @course_id IS NULL
        THROW 50003, 'Student and course are required.', 1;

    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50004, 'No student record was found for that person.', 1;

    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50003, 'The selected course does not exist.', 1;

    IF EXISTS (SELECT 1 FROM Completed_Course WHERE student_id = @student_id AND course_id = @course_id)
        THROW 50002, 'This course is already recorded as completed.', 1;

    INSERT INTO Completed_Course (student_id, course_id) VALUES (@student_id, @course_id);
PRINT 'Completed course added successfully.';
END;

GO

