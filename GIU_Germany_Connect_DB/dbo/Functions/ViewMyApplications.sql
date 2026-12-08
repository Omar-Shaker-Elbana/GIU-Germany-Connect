
CREATE FUNCTION dbo.ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    -- opp_id added (corrected missing output) so the web app can link/check applications by opportunity.
    SELECT a.app_id, a.opp_id, o.title, o.type, a.app_date, a.status, a.decision_date,
           (SELECT MIN(i.[date])
            FROM Interview i
            WHERE i.app_id = a.app_id AND i.[date] > GETDATE()) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);

GO

