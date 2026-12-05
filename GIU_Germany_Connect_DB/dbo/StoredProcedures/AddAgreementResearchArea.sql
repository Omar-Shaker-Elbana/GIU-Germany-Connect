
CREATE PROCEDURE AddAgreementResearchArea(@agreement_id int,@area_id int)
AS
BEGIN
    INSERT INTO Res_Agr_Area (agreement_id, area_id)
    VALUES (@agreement_id, @area_id);
    PRINT 'Research area added to agreement successfully.';
END;

GO

