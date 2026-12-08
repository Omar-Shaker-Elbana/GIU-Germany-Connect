
CREATE PROCEDURE SubmitThesisTopic
    @provider_id int,
    @title varchar(200),
    @description varchar(1000),
    @app_open_date date,
    @app_close_date date,
    @capacity int,
    @location_mode varchar(30),
    @agreement_id int,
    @expected_outcomes varchar(500),
    @funding_info varchar(300),
    @travel_info varchar(300),
    @accommodation_info varchar(300),
    @supervisor_id int,
    @co_supervisor_id int
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Thesis', 'Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        INSERT INTO Thesis_Topic (opp_id, expected_outcomes, funding_info, travel_info, accommodation_info, supervisor_id, co_supervisor_id, provider_id)
        VALUES (@new_opp_id, @expected_outcomes, @funding_info, @travel_info, @accommodation_info, @supervisor_id, @co_supervisor_id, @provider_id);

        COMMIT TRANSACTION;

        PRINT 'Thesis Topic submitted successfully with Opp ID: ' + CAST(@new_opp_id AS VARCHAR(10));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;

GO

