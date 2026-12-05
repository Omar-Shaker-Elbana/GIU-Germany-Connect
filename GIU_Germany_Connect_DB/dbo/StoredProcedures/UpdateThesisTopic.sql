


CREATE PROCEDURE UpdateThesisTopic
    @opp_id int,
    @description varchar(1000),
    @capacity int,
    @app_close_date date
AS
BEGIN
    UPDATE Opportunity
    SET description = @description, capacity = @capacity, app_close_date = @app_close_date
    WHERE opp_id = @opp_id
    PRINT 'Thesis Topic is updated successfully';
END;

GO

