
CREATE FUNCTION dbo.BrowseOpenOpportunities (@type varchar(30))
RETURNS TABLE
AS
RETURN
(
    -- opp_id added so the web app can navigate to details/apply (corrected missing output).
    -- @type IS NULL returns all OPEN opportunity types (student browse).
    -- @type = '__ALL__' returns all opportunities regardless of status/type (management listing; corrected extension).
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

