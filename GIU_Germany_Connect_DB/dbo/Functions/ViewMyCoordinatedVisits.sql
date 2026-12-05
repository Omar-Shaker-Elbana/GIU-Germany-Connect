

CREATE FUNCTION ViewMyCoordinatedVisits (@coordinator_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS visiting_professor,
    PV.start_date,
    PV.end_date,
    PV.[status] as [Status],
    (SELECT COUNT(seq_no) FROM Agenda_Item WHERE visit_id = PV.visit_id) AS NumberOfAgendaItems

    FROM Person P
    INNER JOIN Professor_Visit PV ON PV.partner_prof_id = P.person_id
    WHERE PV.coordinator_id = @coordinator_id
);

GO

