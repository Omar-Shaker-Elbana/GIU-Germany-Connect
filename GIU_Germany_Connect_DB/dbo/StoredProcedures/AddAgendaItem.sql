CREATE PROCEDURE dbo.AddAgendaItem (
    @visit_id int,
    @activity_type varchar(30),
    @title varchar(200),
    @date_time datetime,
    @location varchar(100),
    @audience varchar(100)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_start date, @v_end date;
    SELECT @v_start = start_date, @v_end = end_date
    FROM dbo.Professor_Visit
    WHERE visit_id = @visit_id;

    IF @v_start IS NULL
        THROW 50003, 'Visit not found. Verify the visit ID and try again.', 1;

    IF CAST(@date_time AS DATE) < @v_start OR CAST(@date_time AS DATE) > @v_end
        THROW 50003, 'Activity date must fall between the visit start and end dates. Adjust the date and time to match the visit window.', 1;

    DECLARE @seq_no int;
    SELECT @seq_no = ISNULL(MAX(seq_no), 0) + 1 FROM dbo.Agenda_Item WHERE visit_id = @visit_id;

    INSERT INTO dbo.Agenda_Item (visit_id, seq_no, activity_type, title, date_time, location, audience)
    VALUES (@visit_id, @seq_no, @activity_type, @title, @date_time, @location, @audience);
END;
GO


