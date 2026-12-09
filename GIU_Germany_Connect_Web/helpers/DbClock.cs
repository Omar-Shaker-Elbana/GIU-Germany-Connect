using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Helpers;

// The stored procedures decide "today" with SQL Server's GETDATE(). Controllers that make the same
// decision must use that clock too, otherwise the web server and the database can disagree around midnight
// when they run in different time zones.
public static class DbClock
{
    public static async Task<DateTime> TodayAsync(DbContext context)
    {
        var now = await context.Database
            .SqlQuery<DateTime>($"SELECT GETDATE() AS Value")
            .SingleAsync();
        return now.Date;
    }
}
