
CREATE PROCEDURE UpdateOpportunityStatus
    @opp_id   INT ,
    @status  VARCHAR(30)
AS
BEGIN
       UPDATE Opportunity
      SET status= @status
    WHERE opp_id = @opp_id;
    
    SELECT 'Opportunity status updated successfully' AS Message;
END;

GO

