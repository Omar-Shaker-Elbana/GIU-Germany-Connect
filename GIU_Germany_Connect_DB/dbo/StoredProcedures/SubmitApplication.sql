

CREATE PROCEDURE dbo.SubmitApplication
    @student_id INT, @opp_id INT, @info VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM Opportunity
        WHERE opp_id = @opp_id
          AND status = 'Open'
          AND app_open_date IS NOT NULL
          AND app_close_date IS NOT NULL
          AND CAST(GETDATE() AS date) >= app_open_date
          AND CAST(GETDATE() AS date) <= app_close_date
    )
    BEGIN
        SELECT CAST(0 AS bit) AS Success,
               'Cannot submit application. The opportunity is not open for applications at this time (check its status and application period).' AS Message;
    END
    ELSE IF (SELECT COUNT(*) FROM Application WHERE student_id = @student_id AND opp_id = @opp_id) > 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You have already applied for this opportunity.' AS Message;
    END
    ELSE IF @opp_id NOT IN (SELECT opp_id FROM dbo.ViewEligibleOpportunities(@student_id))
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You are not eligible for this opportunity. Check the opportunity requirements (program, prerequisite courses, and skills).' AS Message;
    END
    ELSE
    BEGIN
        INSERT INTO Application (student_id, opp_id, app_date, status, info)
        VALUES (@student_id, @opp_id, GETDATE(), 'Pending', @info);
        SELECT CAST(1 AS bit) AS Success, 'Application submitted successfully.' AS Message;
    END
END;

GO

