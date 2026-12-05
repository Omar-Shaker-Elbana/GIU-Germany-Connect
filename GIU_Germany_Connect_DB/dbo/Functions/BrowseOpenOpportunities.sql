
CREATE FUNCTION BrowseOpenOpportunities (@type varchar(30))
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, o.location_mode, o.type, o.app_close_date, o.capacity - (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS remaining_capacity
    FROM Opportunity o
    WHERE o.type = @type AND o.status = 'Open'
);

GO

