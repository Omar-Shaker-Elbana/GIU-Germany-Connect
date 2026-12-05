CREATE PROCEDURE AddDepartment(@name varchar(150), @description varchar(500),
@faculty_id int)
AS
BEGIN
   
    INSERT INTO Department (name, description, faculty_id)
    VALUES (@name, @description, @faculty_id);
    PRINT 'Department Created';
end;

GO

