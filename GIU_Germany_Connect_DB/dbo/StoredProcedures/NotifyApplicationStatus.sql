
CREATE PROCEDURE NotifyApplicationStatus
    @app_id INT
AS
BEGIN
    DECLARE @student_id INT;
    DECLARE @status VARCHAR(30);
    DECLARE @message VARCHAR(255);

    SELECT
        @student_id = student_id,
        @status = status
    FROM Application
    WHERE app_id = @app_id;

    IF @student_id IS NULL
    BEGIN
        PRINT 'Application not found';
        RETURN;
    END;

    SET @message = 'Your application status is now: ' + @status;

    INSERT INTO Notification
    (
        [message],
        timestamp,
        category,
        urgency,
        read_status,
        recipient_id
    )
    VALUES
    (
        @message,
        GETDATE(),
        'Application',
        'Medium',
        'Unread',
        @student_id
    );

    SELECT @message AS NotificationMessage;
END;

GO

