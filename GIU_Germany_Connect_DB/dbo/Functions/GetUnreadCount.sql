
CREATE FUNCTION GetUnreadCount
(
    @recipient_id INT
)
RETURNS INT
AS
BEGIN
    DECLARE @count INT;

    SELECT @count = COUNT(*)
    FROM Notification
    WHERE recipient_id = @recipient_id
      AND read_status = 'Unread';

    RETURN @count;
END;

GO

