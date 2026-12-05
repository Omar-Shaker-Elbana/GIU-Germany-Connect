
CREATE PROCEDURE AddRequiredSkill
    @opp_id INT,
    @skill_id INT
AS
BEGIN

    INSERT  INTO Opp_Skill  (opp_id, skill_id)
    VALUES (@opp_id, @skill_id) ;
    
    SELECT ' Required skill added successfully' AS Message;
END;

GO

