
CREATE FUNCTION ViewMyParticipations (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, p.start_date, p.end_date, p.status, 'Mobility' AS type
    FROM Mobility m INNER JOIN Participation p ON m.part_id = p.part_id
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
    UNION ALL
    SELECT o.title, p.start_date, p.end_date, p.status, 'Short Program' AS type
    FROM Program_Participation pp INNER JOIN Participation p ON pp.part_id = p.part_id
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
    UNION ALL
    SELECT o.title, p.start_date, p.end_date, p.status, 'Thesis' AS type
    FROM Participation p
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
      AND o.type = 'Thesis'
      AND NOT EXISTS (SELECT 1 FROM Mobility m WHERE m.part_id = p.part_id)
      AND NOT EXISTS (SELECT 1 FROM Program_Participation pp WHERE pp.part_id = p.part_id)
);

GO

