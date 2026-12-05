
CREATE PROCEDURE ClosePlacement
    @opp_id int,
    @offered_by_rep_id int
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND offered_by_rep_id = @offered_by_rep_id)
    BEGIN
        UPDATE Opportunity
        SET [status] = 'Closed'
        WHERE opp_id = @opp_id;
        PRINT 'Placement closed successfully.';
    END
    ELSE
    BEGIN
        PRINT 'Error: Placement not found or you do not have permission to close it.';
    END
END;

GO

