
CREATE PROCEDURE AddEligibleProgram
    @opp_id INT,
    @program_id INT
AS
BEGIN
    INSERT INTO Opp_Eligible_Program (opp_id, program_id)
    VALUES (@opp_id, @program_id);
    
    SELECT 'Confirmation: Eligible program added successfully' AS Message;
END;

GO

