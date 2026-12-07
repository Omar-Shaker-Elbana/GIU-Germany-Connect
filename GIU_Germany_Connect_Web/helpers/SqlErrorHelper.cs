using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Logging;

namespace GIU_Germany_Connect_Web.Helpers;

// Turns SQL Server error numbers into messages a user can act on.
public static class SqlErrorHelper
{
    public static string Describe(SqlException ex, string duplicateMessage, string invalidReferenceMessage)
    {
        switch (ex.Number)
        {
            case 2627: // primary key / unique constraint violated
            case 2601: // unique index violated
            case 50002: // duplicate found by a stored procedure
                return duplicateMessage;

            case 547:   // foreign key or CHECK constraint violated
            case 50003: // value rejected by a stored procedure
                return invalidReferenceMessage;

            case 50004: // stored procedure found no matching student
                return "No student record was found for your account, so nothing was updated.";

            case 50001: // text a VARCHAR column cannot store
                return "The text contains characters this system cannot store. Please use Latin letters only (accented letters such as \u00fc or \u00e9 are fine).";

            case 8152: // string would be truncated
            case 2628:
                return "One of the values is too long. Please shorten the text and try again.";

            default:
                return "The database could not complete the request. Please check your input and try again.";
        }
    }

    // Writes unexpected SQL errors to the log. Duplicate-key, constraint and stored-procedure
    // validation errors are normal user mistakes that Describe() already explains on screen.
    public static void LogUnexpected(ILogger logger, SqlException ex, string action)
    {
        if (ex.Number is 2627 or 2601 or 547 or 50001 or 50002 or 50003 or 50004) return;

        logger.LogError(ex, "{Action} failed with SQL error {SqlErrorNumber}.", action, ex.Number);
    }
}