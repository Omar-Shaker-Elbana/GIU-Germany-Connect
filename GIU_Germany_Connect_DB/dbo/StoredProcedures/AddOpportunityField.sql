
CREATE PROCEDURE AddOpportunityField
    @opp_id INT,
    @field_id INT
AS
BEGIN
    INSERT INTO Opp_Field (opp_id, field_id)
    VALUES (@opp_id, @field_id);
    
    SELECT 'Confirmation: Field added successfully' AS Message;
END;

GO

