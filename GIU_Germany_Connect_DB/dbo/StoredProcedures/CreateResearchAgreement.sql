
CREATE PROCEDURE CreateResearchAgreement(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @ip_terms varchar(500), @funding_framework varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
    
    SET @agreement_id = SCOPE_IDENTITY();
    
    INSERT INTO Research_Agreement (agreement_id, ip_terms, funding_framework)
    VALUES (@agreement_id, @ip_terms, @funding_framework);
    
    PRINT 'Research Agreement created successfully.';
END;

GO

