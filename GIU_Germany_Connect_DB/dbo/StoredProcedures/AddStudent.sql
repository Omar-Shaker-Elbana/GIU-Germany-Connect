
CREATE PROCEDURE AddStudent(@full_name varchar(150), @email varchar(150), @phone varchar(30), @student_no
varchar(20), @current_semester int, @gpa decimal(3,2), @language_level varchar(30), @cv
varchar(300), @program_id int)
AS
BEGIN
DECLARE @person_id int;
INSERT INTO [dbo].[Person](full_name, email, phone, account_status) VALUES (@full_name, @email, @phone, 'Active');
SET @person_id = SCOPE_IDENTITY();
INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
    VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);
    PRINT 'Student Created';
    end;

GO

