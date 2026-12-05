
CREATE FUNCTION ViewMyInterviews (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, i.[date], i.[time], i.location_mode, i.outcome
    FROM Interview i INNER JOIN Application a ON i.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);

GO

