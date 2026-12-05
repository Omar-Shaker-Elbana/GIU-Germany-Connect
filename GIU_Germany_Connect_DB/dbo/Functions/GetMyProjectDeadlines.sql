
CREATE FUNCTION GetMyProjectDeadlines (@academic_id int, @days_ahead int)
RETURNS TABLE
AS
RETURN
(
   SELECT R.title AS project,
   P.deadline as deadline,
   DATEDIFF(day, GETDATE(), P.deadline) AS days_remaining

   FROM Research_Project R
   INNER JOIN GIU_Participates G ON R.project_id = G.project_id
   INNER JOIN Project_Deadline P ON P.project_id = G.project_id
   WHERE G.academic_id = @academic_id
   AND DATEDIFF(day, GETDATE(), P.deadline) BETWEEN 0 AND @days_ahead
);

GO

