
CREATE PROCEDURE AddPartnerProfessor(@full_name varchar(150), @email varchar(150), @phone varchar(30), @title varchar(50), @pdept_id int)
AS
BEGIN
  DECLARE @person_id int;  
  INSERT INTO [dbo].[Person](full_name, email, phone, account_status) VALUES (@full_name,@email,@phone,'Active');
  SET @person_id = SCOPE_IDENTITY();
  INSERT INTO Partner_Professor(person_id, title, pdept_id) VALUES(@person_id,@title,@pdept_id);
  PRINT 'Partner Professor. Created';
end;

GO

