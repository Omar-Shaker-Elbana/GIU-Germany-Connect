
CREATE PROCEDURE CompleteProfessorVisit
    @visit_id int,
    @follow_up_report varchar(1000)
AS
BEGIN
    UPDATE Professor_Visit
    SET status = 'Completed', follow_up_report = @follow_up_report
    WHERE visit_id = @visit_id;
    PRINT 'Visit completed successfully.';
END;

GO

