
CREATE PROCEDURE RemoveResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    DELETE FROM GIU_Interest
    WHERE academic_id = @academic_id AND area_id = @area_id;
    PRINT 'Research interest removed successfully.';

END;

GO

