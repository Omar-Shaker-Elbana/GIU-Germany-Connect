

CREATE PROCEDURE SubmitApplication
    @student_id INT, @opp_id INT, @info VARCHAR(500)
AS
BEGIN
    IF (SELECT COUNT(*) FROM Opportunity WHERE opp_id = @opp_id AND status = 'Open') = 0
    BEGIN
        PRINT 'Cannot submit application. Opportunity is not open.';
    END
    ELSE IF (SELECT COUNT(*) FROM Application WHERE student_id = @student_id AND opp_id = @opp_id) > 0
    BEGIN
        PRINT 'Cannot submit application. You have already applied for this opportunity.';
    END
    ELSE IF @opp_id NOT IN (SELECT opp_id FROM dbo.ViewEligibleOpportunities(@student_id))
    BEGIN
        PRINT 'Cannot submit application. You are not eligible for this opportunity.';
    END
    ELSE
    BEGIN
        INSERT INTO Application (student_id, opp_id, app_date, status, info)
        VALUES (@student_id, @opp_id, GETDATE(), 'Pending', @info);
        PRINT 'Application submitted successfully.';
    END
END;

GO

