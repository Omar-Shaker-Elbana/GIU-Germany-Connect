
CREATE PROCEDURE UpdateMobilityStatus
    @part_id INT,
    @pre_travel_status VARCHAR(50),
    @during_status VARCHAR(50),
    @post_status VARCHAR(50),
    @final_outcome VARCHAR(300)
AS
BEGIN
    UPDATE Mobility
    SET pre_travel_status = @pre_travel_status,
        during_status = @during_status,
        post_status = @post_status,
        final_outcome = @final_outcome
    WHERE part_id = @part_id;
    
    SELECT 'Mobility status updated successfully' AS Message;
END;

GO

