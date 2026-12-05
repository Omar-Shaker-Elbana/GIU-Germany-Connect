
CREATE PROCEDURE UpdateVisitStatus(@visit_id int,
    @status varchar(30))
AS
BEGIN
    UPDATE Professor_Visit
    SET status = @status
    WHERE visit_id = @visit_id;
    PRINT 'Visit status updated successfully.';
END;

GO

