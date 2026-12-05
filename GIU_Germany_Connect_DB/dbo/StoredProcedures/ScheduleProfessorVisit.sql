
CREATE PROCEDURE ScheduleProfessorVisit(@partner_prof_id int, @host_faculty_id int, @coordinator_id int, 
    @agreement_id int, @start_date date, @end_date date, 
    @purpose varchar(300), @travel_arr varchar(300), @accommodation_arr varchar(300))
AS
BEGIN
    INSERT INTO Professor_Visit (start_date, end_date, purpose, travel_arr, accommodation_arr, status, partner_prof_id, host_faculty_id, coordinator_id, agreement_id)
    VALUES (@start_date, @end_date, @purpose, @travel_arr, @accommodation_arr, 'Scheduled', @partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id);
    
    PRINT 'Visit scheduled successfully.';
END;

GO

