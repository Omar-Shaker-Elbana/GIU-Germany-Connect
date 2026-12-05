
CREATE PROCEDURE AddGIUAcademic(@full_name varchar(150), @email varchar(150), @phone varchar(30), @academic_rank varchar(50), @dept_id int)
AS
BEGIN
DECLARE @person_id int;
INSERT INTO [dbo].[Person](full_name, email, phone, account_status) VALUES (@full_name,@email,@phone,'Active');
SET @person_id = SCOPE_IDENTITY();
INSERT INTO GIU_Academic(person_id,academic_rank, dept_id) VALUES(@person_id,@academic_rank,@dept_id);
PRINT 'GIU ACADEMIC Created';
end;

GO

