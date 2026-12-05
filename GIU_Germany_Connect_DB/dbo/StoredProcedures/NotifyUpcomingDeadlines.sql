
CREATE PROCEDURE NotifyUpcomingDeadlines
    @days_ahead INT
AS
BEGIN
    DECLARE @count INT;
    
    SELECT @count = COUNT(DISTINCT s.person_id)
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open'
      AND NOT EXISTS (
          SELECT 1
          FROM Application a
          WHERE a.student_id = s.person_id
            AND a.opp_id = o.opp_id
      );

    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    SELECT 
        'Opportunity closing soon', 
        CURRENT_TIMESTAMP, 
        'Reminder', 
        'High', 
        'Unread', 
        s.person_id
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open'
      AND NOT EXISTS (
          SELECT 1
          FROM Application a
          WHERE a.student_id = s.person_id
            AND a.opp_id = o.opp_id
      );
      
    SELECT CAST(@count AS VARCHAR(20)) + ' notifications sent' AS Message;
END;

GO

