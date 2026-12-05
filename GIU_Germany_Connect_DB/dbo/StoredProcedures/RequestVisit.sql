
CREATE PROCEDURE RequestVisit
    @partner_prof_id int,
    @agreement_id int,
    @host_faculty_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300)
AS
BEGIN
    DECLARE @coord_id INT
    SELECT @coord_id = coordinator_id
    FROM Cooperation_Agreement
    WHERE agreement_id = @agreement_id

    INSERT INTO Professor_Visit (start_date, end_date, status, purpose, host_faculty_id, coordinator_id, partner_prof_id, agreement_id)
    VALUES (@start_date, @end_date, 'Pending', @purpose, @host_faculty_id, @coord_id, @partner_prof_id, @agreement_id);

    DECLARE @new_visit_id INT;
    SET @new_visit_id = SCOPE_IDENTITY();

    PRINT 'Visit requested successfully with Visit ID: ' + CAST(@new_visit_id AS VARCHAR(10));

END;

GO

