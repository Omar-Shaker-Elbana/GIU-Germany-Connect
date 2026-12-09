CREATE FUNCTION dbo.ViewMyCoordinatedVisits (@coordinator_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        PV.visit_id,
        P.full_name AS visiting_professor,
        PV.start_date,
        PV.end_date,
        PV.[status] AS [Status],
        (SELECT COUNT(seq_no) FROM dbo.Agenda_Item WHERE visit_id = PV.visit_id) AS NumberOfAgendaItems
    FROM dbo.Person P
    INNER JOIN dbo.Professor_Visit PV ON PV.partner_prof_id = P.person_id
    WHERE PV.coordinator_id = @coordinator_id
);
GO



