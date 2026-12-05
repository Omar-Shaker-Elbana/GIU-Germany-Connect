

CREATE FUNCTION ViewTopicApplicants (@opp_id int)
RETURNS TABLE
AS
RETURN (
    SELECT P.full_name AS Applicant, PR.name AS Program, S.gpa AS gpa, S.language_level AS LanguageLevel, A.status AS ApplicationStatus,
    (SELECT COUNT(OS.skill_id) FROM Opp_Skill OS INNER JOIN Student_Skill SS ON OS.skill_id = SS.skill_id
    WHERE OS.opp_id = @opp_id AND SS.student_id = S.person_id) AS MatchedSkills

    FROM Person P
    INNER JOIN Student S ON P.person_id = S.person_id
    INNER JOIN Application A ON A.student_id = S.person_id
    INNER JOIN Program PR ON PR.program_id = S.program_id
    WHERE A.opp_id = @opp_id
);

GO

