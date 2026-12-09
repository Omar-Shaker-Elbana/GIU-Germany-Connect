CREATE PROCEDURE dbo.ScheduleProfessorVisit (
    @partner_prof_id int,
    @host_faculty_id int,
    @coordinator_id int,
    @agreement_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300),
    @travel_arr varchar(300),
    @accommodation_arr varchar(300)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50003, 'Visit start date cannot be in the past. Choose today or a future date.', 1;

    DECLARE @ag_status varchar(30), @ag_uni_id int;
    SELECT @ag_status = status, @ag_uni_id = partner_uni_id
    FROM dbo.Cooperation_Agreement
    WHERE agreement_id = @agreement_id;

    IF @ag_uni_id IS NULL
        THROW 50003, 'Selected cooperation agreement does not exist. Choose a valid agreement.', 1;

    IF @ag_status <> 'Active'
        THROW 50003, 'Visits can only be scheduled under an Active agreement. Select an Active agreement.', 1;

    DECLARE @prof_uni_id int;
    SELECT @prof_uni_id = PD.partner_uni_id
    FROM dbo.Partner_Professor PP
    INNER JOIN dbo.Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PP.person_id = @partner_prof_id;

    IF @prof_uni_id IS NULL
        THROW 50003, 'Selected partner professor was not found. Choose a valid professor.', 1;

    IF @prof_uni_id <> @ag_uni_id
        THROW 50003, 'Selected professor does not belong to the agreement''s partner university. Choose a professor from the matching university.', 1;

    INSERT INTO dbo.Professor_Visit (start_date, end_date, purpose, travel_arr, accommodation_arr, status, partner_prof_id, host_faculty_id, coordinator_id, agreement_id)
    VALUES (@start_date, @end_date, @purpose, @travel_arr, @accommodation_arr, 'Scheduled', @partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id);
END;
GO

