
CREATE FUNCTION ViewVisitsInPeriod(@start_date date, @end_date date)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        P.full_name AS Professor,
        U.name AS University,
        F.name AS HostFaculty,
        V.start_date,
        V.end_date,
        V.status,
        (SELECT COUNT(*) FROM Agenda_Item AI WHERE AI.visit_id = V.visit_id) AS NumberOfAgendaItems
    FROM Professor_Visit V
    INNER JOIN Person P ON V.partner_prof_id = P.person_id
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    INNER JOIN University U ON PD.partner_uni_id = U.uni_id
    INNER JOIN Faculty F ON V.host_faculty_id = F.faculty_id
    WHERE V.start_date >= @start_date AND V.end_date <= @end_date
);

GO

