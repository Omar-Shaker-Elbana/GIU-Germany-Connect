


CREATE PROCEDURE DeclarePartnerInterest
    @partner_prof_id int, @area_id int
AS
BEGIN
    INSERT INTO PP_Interest (partner_prof_id, area_id)
    VALUES (@partner_prof_id, @area_id);

    PRINT 'Research interest declared successfully.';
END;

GO

