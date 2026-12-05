

CREATE PROCEDURE UpdateAgreementStatus(@agreement_id int,@status varchar(30))
AS
BEGIN
    UPDATE Cooperation_Agreement SET status = @status
    WHERE agreement_id = @agreement_id;
    PRINT 'Agreement status updated successfully.';
END;

GO

