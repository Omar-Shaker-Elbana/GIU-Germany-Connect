USE GIU_Germany_Connect;
GO

ALTER FUNCTION dbo.BrowseOpenOpportunities (@type varchar(30))
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id, o.title, o.location_mode, o.type, o.status, o.app_open_date, o.app_close_date,
           o.capacity - (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS remaining_capacity
    FROM Opportunity o
    WHERE
        (@type = '__ALL__')
        OR (
            (@type IS NULL OR o.type = @type)
            AND o.status = 'Open'
            AND o.app_open_date IS NOT NULL
            AND o.app_close_date IS NOT NULL
            AND CAST(GETDATE() AS date) >= o.app_open_date
            AND CAST(GETDATE() AS date) <= o.app_close_date
        )
);
GO




INSERT INTO Opp_Eligible_Program (opp_id, program_id)
SELECT o.opp_id, p.program_id
FROM Opportunity o CROSS JOIN Program p
WHERE NOT EXISTS (SELECT 1 FROM Opp_Eligible_Program e WHERE e.opp_id = o.opp_id);



SELECT name FROM sys.columns WHERE object_id = OBJECT_ID('dbo.ViewMyApplications');


ALTER FUNCTION dbo.ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT a.app_id, a.opp_id, o.title, o.type, a.app_date, a.status, a.decision_date,
           (SELECT MIN(DATEADD(second,
                               DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                               CAST(i.[date] AS datetime)))
            FROM Interview i
            WHERE i.app_id = a.app_id
              AND DATEADD(second,
                          DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                          CAST(i.[date] AS datetime)) >= GETDATE()) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);
GO

CREATE OR ALTER FUNCTION dbo.ViewMyCoordinatedVisits (@coordinator_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        PV.visit_id,
        P.full_name AS visiting_professor,
        PV.start_date,
        PV.end_date,
        PV.[status] AS [Status],
        (SELECT COUNT(seq_no) FROM dbo.Agenda_Item WHERE visit_id = PV.visit_id) AS NumberOfAgendaItems
    FROM dbo.Person P
    INNER JOIN dbo.Professor_Visit PV ON PV.partner_prof_id = P.person_id
    WHERE PV.coordinator_id = @coordinator_id
);















USE GIU_Germany_Connect;
GO

CREATE OR ALTER PROCEDURE dbo.CreateMobilityProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @mobility_type VARCHAR(50),
    @duration VARCHAR(50),
    @sending_uni_id INT,
    @host_uni_id INT,
    @eligible_program_ids VARCHAR(500) = NULL
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Mobility Program','Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        -- Make the opportunity visible on the students' "Eligible Opportunities" page.
        IF @eligible_program_ids IS NOT NULL
            INSERT INTO Opp_Eligible_Program (opp_id, program_id)
            SELECT DISTINCT @new_opp_id, TRY_CAST(LTRIM(RTRIM([value])) AS INT)
            FROM STRING_SPLIT(@eligible_program_ids, ',')
            WHERE TRY_CAST(LTRIM(RTRIM([value])) AS INT) IS NOT NULL;

        INSERT INTO Mobility_Program (opp_id, mobility_type, duration, sending_uni_id, host_uni_id)
        VALUES (@new_opp_id, @mobility_type, @duration, @sending_uni_id, @host_uni_id);

        COMMIT TRANSACTION;

        SELECT @new_opp_id AS opp_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;

GO


GO


-- 3. (GIU Academic)
CREATE OR ALTER PROCEDURE dbo.CreateShortProgram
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


GO