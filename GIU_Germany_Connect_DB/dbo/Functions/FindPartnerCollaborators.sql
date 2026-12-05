

CREATE FUNCTION FindPartnerCollaborators (@academic_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS PartnerProfessor, U.name AS PartnerUniversity, COUNT(GI.area_id) AS SharedResearchAreas
    FROM GIU_Interest GI
    INNER JOIN PP_Interest PPI ON GI.area_id = PPI.area_id
    INNER JOIN Partner_Professor PP ON PPI.partner_prof_id = PP.person_id
    INNER JOIN Person P ON PP.person_id = P.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    INNER JOIN University U ON PD.partner_uni_id = U.uni_id
    WHERE GI.academic_id = @academic_id
    GROUP BY PP.person_id, P.full_name, U.name
);

GO

