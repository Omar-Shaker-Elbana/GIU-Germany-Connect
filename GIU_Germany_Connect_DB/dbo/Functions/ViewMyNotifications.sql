
CREATE FUNCTION ViewMyNotifications
(
    @recipient_id INT,
    @unread_only BIT
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        notif_id,
        [message],
        [timestamp],
        category,
        urgency,
        read_status
    FROM Notification
    WHERE recipient_id = @recipient_id
      AND (@unread_only = 0 OR read_status = 'Unread')
    ORDER BY [timestamp]
    
);

GO

