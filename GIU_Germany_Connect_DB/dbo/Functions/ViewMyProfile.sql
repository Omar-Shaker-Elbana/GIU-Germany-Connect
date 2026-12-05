

CREATE FUNCTION ViewMyProfile (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT Person.*, Student.student_no, Student.current_semester, Student.gpa, Student.language_level, Student.cv,
           Program.name AS program, Department.name AS department, Faculty.name AS faculty
    FROM Person
    Inner Join Student ON Person.person_id = Student.person_id
    Inner Join Program ON Student.program_id = Program.program_id
    Inner Join Department ON Program.dept_id = Department.dept_id
    Inner Join Faculty ON Department.faculty_id = Faculty.faculty_id
    WHERE Person.person_id = @person_id
);

GO

