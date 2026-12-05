

CREATE PROCEDURE EvaluateInterview
    @interview_id int,
    @outcome varchar(50),
    @notes varchar(500)
AS
BEGIN
    UPDATE Interview
    SET outcome = @outcome,notes = @notes
    WHERE interview_id = @interview_id;
    PRINT 'Interview evaluated and updated successfully.';
END;

GO

