CREATE PROCEDURE CreateParticipation
    @app_id INT,
    @start_date DATE,
    @end_date DATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @opp_id INT, @opp_type VARCHAR(50), @host_uni_id INT, @new_part_id INT;

    IF NOT EXISTS (
        SELECT 1
        FROM Application
        WHERE app_id = @app_id AND status = 'Accepted'
    )
    BEGIN
        PRINT 'Cannot create participation. The application is not accepted.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @opp_id = a.opp_id, @opp_type = o.type
        FROM Application a
        INNER JOIN Opportunity o ON o.opp_id = a.opp_id
        WHERE a.app_id = @app_id;

        INSERT INTO Participation ([status], start_date, end_date, app_id)
        VALUES ('Active', @start_date, @end_date, @app_id);

        SET @new_part_id = SCOPE_IDENTITY();

        IF @opp_type = 'Mobility Program'
        BEGIN
            SELECT @host_uni_id = host_uni_id
            FROM Mobility_Program
            WHERE opp_id = @opp_id;

            INSERT INTO Mobility (part_id, host_uni_id)
            VALUES (@new_part_id, @host_uni_id);
        END;
        ELSE IF @opp_type = 'Short Program'
        BEGIN
            INSERT INTO Program_Participation (part_id)
            VALUES (@new_part_id);
        END;

        COMMIT TRANSACTION;
        SELECT @new_part_id AS part_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;

GO

