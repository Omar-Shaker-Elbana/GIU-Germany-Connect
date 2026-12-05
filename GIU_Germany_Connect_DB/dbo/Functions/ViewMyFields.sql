
CREATE FUNCTION ViewMyFields (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT f.name, f.description
    FROM Student
    Inner Join Program_Field ON Student.program_id = Program_Field.program_id
    Inner Join Field f ON Program_Field.field_id = f.field_id
    WHERE Student.person_id = @person_id
);

GO

