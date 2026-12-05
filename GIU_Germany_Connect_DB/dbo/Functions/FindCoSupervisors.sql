
CREATE FUNCTION FindCoSupervisors (@opp_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647) P.full_name AS PartnerProfessor, COUNT(TA.area_id) AS SharedAreasCount
    FROM Thesis_Area TA
    INNER JOIN PP_Interest PPI on TA.area_id = PPI.area_id
    INNER JOIN Partner_Professor PP ON PPI.partner_prof_id = PP.person_id
    INNER JOIN Person P ON PP.person_id = P.person_id
    WHERE TA.opp_id = @opp_id
    GROUP BY PP.person_id, P.full_name
    ORDER BY SharedAreasCount DESC
);

GO

