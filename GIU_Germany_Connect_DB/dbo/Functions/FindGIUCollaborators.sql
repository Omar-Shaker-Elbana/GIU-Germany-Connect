
CREATE FUNCTION FindGIUCollaborators (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.full_name AS GIUAcademic,
        D.[name] AS Department,
        COUNT(GA_RA.area_id) AS SharedResearchAreas
    FROM PP_Interest PP_RA
    INNER JOIN GIU_Interest GA_RA ON PP_RA.area_id = GA_RA.area_id
    INNER JOIN GIU_Academic GA ON GA_RA.academic_id = GA.person_id
    INNER JOIN Person P ON GA.person_id = P.person_id
    INNER JOIN Department D ON GA.dept_id = D.dept_id
    WHERE PP_RA.partner_prof_id = @partner_prof_id
    GROUP BY GA.person_id, P.full_name, D.name
);

GO

