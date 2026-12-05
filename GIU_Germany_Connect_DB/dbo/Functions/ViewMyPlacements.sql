

CREATE FUNCTION ViewMyPlacements (@offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS opportunity, O.[status] AS [Status], O.capacity AS Capacity,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = O.opp_id) AS applications,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = O.opp_id AND [status] = 'Accepted') AS accepted_students

    FROM Opportunity O

    WHERE O.offered_by_rep_id = @offered_by_rep_id
);

GO

