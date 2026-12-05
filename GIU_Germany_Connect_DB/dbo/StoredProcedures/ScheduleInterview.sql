
CREATE PROCEDURE ScheduleInterview
    @app_id INT,
    @date DATE,
    @time TIME,
    @location_mode VARCHAR(30)
AS
BEGIN
    INSERT INTO Interview (app_id, date, time, location_mode)
    VALUES (@app_id, @date, @time, @location_mode);
    
    DECLARE @new_interview_id INT;
    SET @new_interview_id = SCOPE_IDENTITY();
    
    SELECT @new_interview_id AS interview_id;
END;

GO

