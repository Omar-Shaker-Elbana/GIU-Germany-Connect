
CREATE PROCEDURE AddAgendaItem(@visit_id int, @activity_type varchar(30), @title varchar(200),
    @date_time datetime, @location varchar(100), @audience varchar(100))
AS
BEGIN
    DECLARE @seq_no int;
    SELECT @seq_no = ISNULL(MAX(seq_no), 0) + 1 FROM Agenda_Item WHERE visit_id = @visit_id;
    
    INSERT INTO Agenda_Item (visit_id, seq_no, activity_type, title, date_time, location, audience)
    VALUES (@visit_id, @seq_no, @activity_type, @title, @date_time, @location, @audience);

    PRINT 'Agenda item ' + CAST(@seq_no AS VARCHAR(10)) + ' added successfully.';
END;

GO

