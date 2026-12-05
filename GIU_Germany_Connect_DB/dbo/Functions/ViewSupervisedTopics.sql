
CREATE FUNCTION ViewSupervisedTopics (@supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS Topic,P.full_name AS Co_Supervisor, O.capacity AS Capacity,
    (SELECT COUNT(app_id) FROM Application A WHERE A.opp_id = O.opp_id) AS NumberOfApplications,
    (SELECT COUNT(app_id) FROM Application A WHERE A.opp_id = O.opp_id AND A.status = 'Accepted') AS AcceptedStudents

    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person P ON TT.co_supervisor_id = P.person_id
    WHERE TT.supervisor_id = @supervisor_id
);

GO

