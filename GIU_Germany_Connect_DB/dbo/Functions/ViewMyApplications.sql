
CREATE FUNCTION ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT a.app_id, o.title, o.type, a.app_date, a.status, a.decision_date,
           (SELECT MIN(i.[date])
            FROM Interview i
            WHERE i.app_id = a.app_id AND i.[date] > GETDATE()) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);

GO

