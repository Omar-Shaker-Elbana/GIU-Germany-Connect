
CREATE FUNCTION GetSkillMatch (@student_id int, @opp_id int)
RETURNS decimal(5,2)
AS
BEGIN

    DECLARE @TotalRequired DECIMAL(5,2);
    DECLARE @StudentHas DECIMAL(5,2);
    DECLARE @MatchPercentage DECIMAL(5,2);

    SELECT @TotalRequired = COUNT(skill_id)
    FROM Opp_Skill
    WHERE opp_id = @opp_id;

    SELECT @StudentHas = COUNT(OS.skill_id)
    FROM Opp_Skill OS
    INNER JOIN Student_Skill SS ON OS.skill_id = SS.skill_id
    WHERE OS.opp_id = @opp_id AND SS.student_id = @student_id;

    IF @TotalRequired = 0
        SET @MatchPercentage = 0.00;
    ELSE
        SET @MatchPercentage = (@StudentHas / @TotalRequired) * 100.00;

    RETURN @MatchPercentage;

END;

GO

