
CREATE PROCEDURE UpdateAccountStatus(@person_id int, @account_status varchar(20))
AS
BEGIN
UPDATE Person SET account_status = @account_status where person_id = @person_id;
PRINT 'Account is '+@account_status;
end;

GO

