

CREATE FUNCTION ViewMyProfile (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT Person.person_id, Person.full_name, Person.email, Person.phone, Person.account_status,
           Student.student_no, Student.current_semester, Student.gpa, Student.language_level, Student.cv,
           Program.name AS program, Department.name AS department, Faculty.name AS faculty
    FROM Person
    INNER JOIN Student ON Person.person_id = Student.person_id
    LEFT JOIN Program ON Student.program_id = Program.program_id
    LEFT JOIN Department ON Program.dept_id = Department.dept_id
    LEFT JOIN Faculty ON Department.faculty_id = Faculty.faculty_id
    WHERE Person.person_id = @person_id
);

GO