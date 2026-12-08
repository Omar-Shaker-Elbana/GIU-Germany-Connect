CREATE PROCEDURE dbo.CreateMobilityAgreement (
    @title varchar(200),
    @scope varchar(500),
    @start_date date,
    @end_date date,
    @partner_uni_id int,
    @coordinator_id int,
    @exchange_terms varchar(500),
    @double_degree_terms varchar(500),
    @seat_quota int,
    @tuition_arrangement varchar(300)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @seat_quota IS NULL OR @seat_quota <= 0
        THROW 50003, 'Seat quota must be greater than 0. Enter a positive number of student seats.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Partner_University WHERE uni_id = @partner_uni_id)
        THROW 50003, 'Selected partner university does not exist. Choose a valid partner university from the list.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.GIU_Academic WHERE person_id = @coordinator_id)
        THROW 50003, 'Coordinator account was not found. Log in with a valid Cooperation Coordinator account.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @agreement_id int;

        INSERT INTO dbo.Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);

        SET @agreement_id = SCOPE_IDENTITY();

        INSERT INTO dbo.Mobility_Agreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
        VALUES (@agreement_id, @exchange_terms, @double_degree_terms, @seat_quota, @tuition_arrangement);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO