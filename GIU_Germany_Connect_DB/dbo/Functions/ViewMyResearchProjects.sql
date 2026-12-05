

CREATE FUNCTION ViewMyResearchProjects (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT RP.title AS project, RP_PP.[role] AS my_role, RP.[status] AS project_status, RA.[name] AS research_area,
    (SELECT COUNT(output_id) FROM Research_Output WHERE project_id = RP.project_id) AS number_of_outputs

    FROM Research_Project RP
    INNER JOIN PP_Participates RP_PP ON RP.project_id = RP_PP.project_id
    LEFT JOIN Project_Area RP_RA ON RP.project_id = RP_RA.project_id
    LEFT JOIN Research_Area RA ON RP_RA.area_id = RA.area_id
    WHERE RP_PP.partner_prof_id = @partner_prof_id
);

GO

