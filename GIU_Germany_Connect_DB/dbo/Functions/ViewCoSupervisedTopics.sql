
CREATE FUNCTION ViewCoSupervisedTopics (@co_supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS topic, P1.full_name AS GIU_supervisor, P2.full_name AS accepted_student
    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    INNER JOIN Person P1 ON TT.supervisor_id = P1.person_id
    LEFT JOIN Application A ON TT.opp_id = A.opp_id AND A.[status] = 'Accepted'
    LEFT JOIN Person P2 ON A.student_id = P2.person_id
    WHERE TT.co_supervisor_id = @co_supervisor_id
);

GO

