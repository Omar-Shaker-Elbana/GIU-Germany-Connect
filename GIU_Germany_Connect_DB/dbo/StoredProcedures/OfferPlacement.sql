
CREATE PROCEDURE OfferPlacement
    @opp_id int,
    @offered_by_rep_id int

AS
BEGIN
    UPDATE Opportunity
    SET offered_by_rep_id = @offered_by_rep_id
    WHERE opp_id = @opp_id

    PRINT 'Existing Opportunity is offered Successfully';
END;

GO

