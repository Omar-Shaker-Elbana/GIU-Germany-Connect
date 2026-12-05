

CREATE FUNCTION ViewTopicsWithoutCoSupervisor ()
RETURNS TABLE
AS
RETURN
(
    SELECT  O.title AS topic, Provider.full_name AS provider, Supervisor.full_name AS supervisor, RA.[name] AS research_area
    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person Provider ON TT.provider_id = Provider.person_id
    LEFT JOIN Person Supervisor ON TT.supervisor_id = Supervisor.person_id
    LEFT JOIN Thesis_Area TA ON TT.opp_id = TA.opp_id
    LEFT JOIN Research_Area RA ON TA.area_id = RA.area_id
    WHERE TT.co_supervisor_id IS NULL
);

GO

