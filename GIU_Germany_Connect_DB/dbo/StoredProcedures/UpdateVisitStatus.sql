CREATE PROCEDURE dbo.UpdateVisitStatus (
    @visit_id int,
    @status varchar(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @status NOT IN ('Pending', 'Scheduled', 'Completed', 'Cancelled')
        THROW 50003, 'Invalid visit status. Choose Pending, Scheduled, Completed, or Cancelled.', 1;

    UPDATE dbo.Professor_Visit
    SET status = @status
    WHERE visit_id = @visit_id;

    IF @@ROWCOUNT = 0
        THROW 50003, 'Visit not found. Verify the visit ID and try again.', 1;
END;
GO
