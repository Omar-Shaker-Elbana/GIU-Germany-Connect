CREATE PROCEDURE dbo.RequestVisit
    @partner_prof_id int,
    @agreement_id int,
    @host_faculty_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50003, 'Visit start date cannot be in the past. Choose today or a future date.', 1;

    DECLARE @coord_id int, @ag_status varchar(30), @ag_uni_id int;
    SELECT @coord_id = coordinator_id, @ag_status = status, @ag_uni_id = partner_uni_id
    FROM dbo.Cooperation_Agreement
    WHERE agreement_id = @agreement_id;

    IF @coord_id IS NULL OR @ag_uni_id IS NULL
        THROW 50003, 'Selected cooperation agreement does not exist. Choose a valid agreement.', 1;

    IF @ag_status <> 'Active'
        THROW 50003, 'Visit requests can only be submitted under an Active agreement.', 1;

    DECLARE @prof_uni_id int;
    SELECT @prof_uni_id = PD.partner_uni_id
    FROM dbo.Partner_Professor PP
    INNER JOIN dbo.Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PP.person_id = @partner_prof_id;

    IF @prof_uni_id IS NULL OR @prof_uni_id <> @ag_uni_id
        THROW 50003, 'You can only request a visit under an agreement belonging to your own partner university.', 1;

    INSERT INTO dbo.Professor_Visit (start_date, end_date, status, purpose, host_faculty_id, coordinator_id, partner_prof_id, agreement_id)
    VALUES (@start_date, @end_date, 'Pending', @purpose, @host_faculty_id, @coord_id, @partner_prof_id, @agreement_id);
END;
GO
