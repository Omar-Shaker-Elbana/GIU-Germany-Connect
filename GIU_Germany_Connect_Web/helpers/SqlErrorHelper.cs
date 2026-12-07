using Microsoft.Data.SqlClient;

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
                return duplicateMessage;

            case 547: // foreign key or CHECK constraint violated
                return invalidReferenceMessage;

            case 8152: // string would be truncated
            case 2628:
                return "One of the values is too long. Please shorten the text and try again.";

            default:
                return "The database could not complete the request. Please check your input and try again.";
        }
    }
}