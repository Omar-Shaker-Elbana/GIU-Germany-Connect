
CREATE FUNCTION BrowseFunding
(
    @type VARCHAR(30)
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        fund_id,
        name,
        agency,
        type,
        amount,
        deadline,
        eligibility_conditions,
        status
    FROM Funding_Opportunity
    WHERE type = @type
      AND status = 'Open'
    ORDER BY deadline
    
);

GO

