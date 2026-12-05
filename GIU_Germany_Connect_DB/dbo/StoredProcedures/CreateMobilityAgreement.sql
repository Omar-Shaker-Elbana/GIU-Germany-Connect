
-- 2. (GIU Academic)

CREATE PROCEDURE CreateMobilityAgreement (@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @exchange_terms varchar(500),
    @double_degree_terms varchar(500), @seat_quota int, @tuition_arrangement varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
    
    SET @agreement_id = SCOPE_IDENTITY();
    
    INSERT INTO Mobility_Agreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
    VALUES (@agreement_id, @exchange_terms, @double_degree_terms, @seat_quota, @tuition_arrangement);
    
   PRINT 'Mobility Agreement created successfully.';
END;

GO

