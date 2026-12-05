

CREATE FUNCTION ViewMyUniversityPrograms(@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT PD2.[name] AS department, PP.[name] AS program, PP.degree_level AS degree_level, F.name AS fields
    FROM Partner_Professor PProf
    INNER JOIN Partner_Department PD ON PProf.pdept_id = PD.pdept_id
    INNER JOIN Partner_Department PD2 ON PD.partner_uni_id = PD2.partner_uni_id
    INNER JOIN Partner_Program PP ON PD2.pdept_id = PP.pdept_id
    LEFT JOIN Partner_Program_Field PPF ON PP.pprog_id = PPF.pprog_id
    LEFT JOIN Field F ON PPF.field_id = F.field_id
    WHERE PProf.person_id = @partner_prof_id
);

GO

