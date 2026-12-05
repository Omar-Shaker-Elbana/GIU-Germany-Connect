
CREATE PROCEDURE AddMySkill
    @student_id int,
    @skill_id int
AS
BEGIN
Insert INTO Student_Skill (student_id, skill_id) VALUES (@student_id, @skill_id);
PRINT 'Skill added successfully.';
END;

GO

