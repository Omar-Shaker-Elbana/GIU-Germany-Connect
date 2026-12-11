
CREATE FUNCTION dbo.ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    -- opp_id added (corrected missing output) so the web app can link/check applications by opportunity.
    SELECT a.app_id, a.opp_id, o.title, o.type, a.app_date, a.status, a.decision_date,
           (SELECT MIN(DATEADD(second,
                               DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                               CAST(i.[date] AS datetime)))
            FROM Interview i
            WHERE i.app_id = a.app_id
              AND DATEADD(second,
                          DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                          CAST(i.[date] AS datetime)) >= GETDATE()) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);

GO

