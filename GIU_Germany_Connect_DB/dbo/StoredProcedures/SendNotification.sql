
CREATE PROCEDURE SendNotification
    (@recipient_id int,
    @message varchar(500),
    @category varchar(30),
    @urgency varchar(20))
AS
BEGIN
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES (@message, GETDATE(), @category, @urgency, 'Unread', @recipient_id);
    
    PRINT 'Notification sent successfully.' ;
END;

GO

