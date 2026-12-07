
CREATE PROCEDURE dbo.UpdateAccountStatus(@person_id int, @account_status varchar(20))
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Person WHERE person_id = @person_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Person not found.' AS Message;
        RETURN;
    END

    UPDATE Person SET account_status = @account_status WHERE person_id = @person_id;
    SELECT CAST(1 AS bit) AS Success, 'Account status updated to ' + @account_status + '.' AS Message;
END;
GO

