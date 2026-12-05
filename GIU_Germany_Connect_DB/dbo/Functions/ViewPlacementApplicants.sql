

CREATE FUNCTION ViewPlacementApplicants (@opp_id int, @offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS applicant, Pr.[name] AS program, S.gpa, Sk.[name] AS skill, A.[status] AS application_status
    FROM Application A
    INNER JOIN Opportunity O ON A.opp_id = O.opp_id
    INNER JOIN Student S ON A.student_id = S.person_id
    INNER JOIN Person P ON S.person_id = P.person_id
    INNER JOIN Program Pr ON S.program_id = Pr.program_id
    LEFT JOIN Student_Skill SS ON S.person_id = SS.student_id
    LEFT JOIN Skill Sk ON SS.skill_id = Sk.skill_id
    WHERE A.opp_id = @opp_id AND O.offered_by_rep_id = @offered_by_rep_id
);

GO

