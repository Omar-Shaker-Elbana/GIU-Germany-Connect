
CREATE FUNCTION dbo.ViewMySubmittedTopics (@provider_id int)
RETURNS TABLE
AS
RETURN
(
    -- opp_id added (corrected missing output) so the web app can navigate/manage the topic.
    SELECT O.opp_id, O.title AS topic, O.[status] AS [status], P1.full_name AS supervisor, P2.full_name AS co_supervisor,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = TT.opp_id) AS applications,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = TT.opp_id AND [status] = 'Accepted') AS accepted_students

    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person P1 ON TT.supervisor_id = P1.person_id
    LEFT JOIN Person P2 ON TT.co_supervisor_id = P2.person_id
    WHERE TT.provider_id = @provider_id
);

GO

