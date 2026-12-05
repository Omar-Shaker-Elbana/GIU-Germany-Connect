
CREATE PROCEDURE  AddRelevantDate
     @opp_id INT, 
    @relevant_date DATE
AS
BEGIN
    INSERT  INTO Opp_Relevant_Date    (opp_id, relevant_date)
    VALUES (@opp_id, @relevant_date);
    
    SELECT 'Relevant date added successfully' AS Message;
END;

GO

