
CREATE PROCEDURE AddCompanyRep(@full_name varchar(150),
@email varchar(150), @phone varchar(30), @company_name varchar(150), 
@sector varchar(100), @position varchar(100), @location varchar(100))
AS
BEGIN
 DECLARE @person_id int;  
  INSERT INTO [dbo].[Person](full_name, email, phone, account_status) VALUES (@full_name,@email,@phone,'Active');
  SET @person_id = SCOPE_IDENTITY();
  INSERT INTO Company_Rep(person_id, company_name, sector, position, location)
  VALUES(@person_id,@company_name,@sector,@position,@location);
  PRINT 'Company Rep. Created';
end;

GO

