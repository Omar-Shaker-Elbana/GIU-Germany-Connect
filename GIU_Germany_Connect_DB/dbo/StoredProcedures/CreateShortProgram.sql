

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
    @host_uni_id INT
AS
BEGIN
    INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
    VALUES (@title, @description, 'Short Program','Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);
    
    DECLARE @new_opp_id INT;
    SET @new_opp_id = SCOPE_IDENTITY();
    
    INSERT INTO Short_Program (opp_id, duration, [location], hosting_arrangements, host_uni_id)
    VALUES (@new_opp_id, @duration, @location, @hosting_arrangements, @host_uni_id);
    
    SELECT @new_opp_id AS opp_id;
END;

GO

