

-- 3. (GIU Academic)
CREATE PROCEDURE CreateShortProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @duration VARCHAR(50),
    @location VARCHAR(100),
    @hosting_arrangements VARCHAR(300),
    @host_uni_id INT,
    @eligible_program_ids VARCHAR(500) = NULL
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Short Program','Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        -- Make the opportunity visible on the students' "Eligible Opportunities" page.
        IF @eligible_program_ids IS NOT NULL
            INSERT INTO Opp_Eligible_Program (opp_id, program_id)
            SELECT DISTINCT @new_opp_id, TRY_CAST(LTRIM(RTRIM([value])) AS INT)
            FROM STRING_SPLIT(@eligible_program_ids, ',')
            WHERE TRY_CAST(LTRIM(RTRIM([value])) AS INT) IS NOT NULL;

        INSERT INTO Short_Program (opp_id, duration, [location], hosting_arrangements, host_uni_id)
        VALUES (@new_opp_id, @duration, @location, @hosting_arrangements, @host_uni_id);

        COMMIT TRANSACTION;

        SELECT @new_opp_id AS opp_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;

GO

