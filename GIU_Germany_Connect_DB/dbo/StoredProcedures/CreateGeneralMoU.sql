CREATE PROCEDURE CreateGeneralMoU(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @intent varchar(500), @collab_scope varchar(500), @renewal_terms varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
 
    SET @agreement_id = SCOPE_IDENTITY();
    INSERT INTO General_MoU (agreement_id, intent, collab_scope, renewal_terms)
    VALUES (@agreement_id, @intent, @collab_scope, @renewal_terms);
    
    PRINT 'General MoU created successfully.';
END;

GO

