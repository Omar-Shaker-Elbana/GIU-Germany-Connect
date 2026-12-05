
CREATE PROCEDURE LinkFundingToMobility
    @fund_id INT,
    @part_id INT
AS
BEGIN
    INSERT INTO Fund_Supports_Mobility (fund_id, part_id)
    VALUES (@fund_id, @part_id);
    
    SELECT 'Funding linked to mobility successfully' AS Message;
END;

GO

