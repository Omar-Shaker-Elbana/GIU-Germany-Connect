CREATE PROCEDURE dbo.UpdateAgreementStatus (
    @agreement_id int,
    @status varchar(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @status NOT IN ('Active', 'Expired', 'Terminated', 'Suspended')
        THROW 50003, 'Invalid agreement status. Choose Active, Expired, Terminated, or Suspended.', 1;

    UPDATE dbo.Cooperation_Agreement
    SET status = @status
    WHERE agreement_id = @agreement_id;

    IF @@ROWCOUNT = 0
        THROW 50003, 'Agreement not found. Verify the agreement ID and try again.', 1;
END;
GO


