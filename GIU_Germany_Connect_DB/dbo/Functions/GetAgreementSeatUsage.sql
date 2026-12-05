
CREATE FUNCTION GetAgreementSeatUsage(@agreement_id int)
RETURNS decimal(5,2)
AS
BEGIN
    DECLARE @quota int;
    DECLARE @used int;
    DECLARE @usage decimal(5,2);

    SELECT @quota = seat_quota 
    FROM Mobility_Agreement 
    WHERE agreement_id = @agreement_id;

    IF @quota IS NULL OR @quota = 0
        RETURN 0.00;

    SELECT @used = COUNT(A.app_id)
    FROM Opportunity O
    JOIN Application A ON O.opp_id = A.opp_id
    WHERE O.agreement_id = @agreement_id AND A.status = 'Accepted';

    SET @usage = (@used*100.00) / @quota;
    
    RETURN @usage;
END;

GO

