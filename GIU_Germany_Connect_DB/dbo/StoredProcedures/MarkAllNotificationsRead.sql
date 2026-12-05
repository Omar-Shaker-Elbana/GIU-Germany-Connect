
CREATE PROCEDURE MarkAllNotificationsRead
    @recipient_id INT
AS
BEGIN
    DECLARE @updated_count INT;

    UPDATE Notification
    SET read_status = 'Read'
    WHERE recipient_id = @recipient_id
      AND read_status = 'Unread';

    SET @updated_count = @@ROWCOUNT;

    SELECT CAST(@updated_count AS VARCHAR(10))
           + ' notifications marked as read' AS Confirmation;
END;

GO

