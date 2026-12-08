
CREATE PROCEDURE AddMySkill
    @student_id int,
    @skill_id int
AS
BEGIN
    IF @student_id IS NULL OR @skill_id IS NULL
        THROW 50003, 'Student and skill are required.', 1;

    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50004, 'No student record was found for that person.', 1;

    IF NOT EXISTS (SELECT 1 FROM Skill WHERE skill_id = @skill_id)
        THROW 50003, 'The selected skill does not exist.', 1;

    IF EXISTS (SELECT 1 FROM Student_Skill WHERE student_id = @student_id AND skill_id = @skill_id)
        THROW 50002, 'This skill is already recorded for the student.', 1;

    INSERT INTO Student_Skill (student_id, skill_id) VALUES (@student_id, @skill_id);
PRINT 'Skill added successfully.';
END;

GO

