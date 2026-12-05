
CREATE FUNCTION ViewVisitAgenda (@visit_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647) *
    FROM Agenda_Item
    WHERE visit_id = @visit_id
    ORDER BY seq_no
    
);

GO

