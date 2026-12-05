
CREATE PROCEDURE  AddLanguageRequirement
    @opp_id INT,
    @language_req VARCHAR(50)
AS
BEGIN
     INSERT INTO  Opp_Language_Req (opp_id,  language_req)
      VALUES (@opp_id, @language_req);
    
    SELECT 'Language requirement added successfully' AS Message ;

END;

GO

