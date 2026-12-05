
CREATE PROCEDURE UpdateProgramParticipation
    @part_id INT,
    @payment_status VARCHAR(30),
    @visa_status VARCHAR(30),
    @travel_status VARCHAR(30)
AS
BEGIN
    UPDATE Program_Participation
    SET payment_status = @payment_status,
        visa_status = @visa_status,
        travel_status = @travel_status
    WHERE part_id = @part_id;
    
    SELECT 'Program participation updated successfully' AS Message;
END;

GO

