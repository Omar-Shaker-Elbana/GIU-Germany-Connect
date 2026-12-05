
CREATE PROCEDURE DeclareResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    INSERT INTO GIU_Interest (academic_id, area_id)
    VALUES (@academic_id,@area_id)
    PRINT 'Research interest declared successfully.';
END;

GO

