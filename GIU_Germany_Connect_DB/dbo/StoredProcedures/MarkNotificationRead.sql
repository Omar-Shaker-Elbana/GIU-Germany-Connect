
CREATE PROCEDURE MarkNotificationRead
    @notif_id INT,
    @recipient_id INT
AS
BEGIN
    UPDATE Notification
    SET read_status = 'Read'
    WHERE notif_id = @notif_id
      AND recipient_id = @recipient_id;

    IF @@ROWCOUNT > 0
        PRINT 'Notification marked as read';
    ELSE
        PRINT 'Notification not found';
END;

GO

