using System.Data;
using Microsoft.AspNetCore.Mvc.ModelBinding;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Helpers;

// The business tables use VARCHAR columns. Before sending text to SQL Server we check whether
// it survives the actual VARCHAR conversion of the target database without losing characters.
// The conversion runs on SQL Server itself, so it follows the database's real collation and
// code page instead of assuming a particular Windows encoding.
public static class SqlTextValidator
{
    // Returns the labels of the supplied fields whose value cannot be stored losslessly.
    // Pure-ASCII values are skipped because every supported code page represents them.
    public static async Task<List<string>> FindUnsupportedFieldsAsync(
        DbContext context,
        params (string Label, string? Value)[] fields)
    {
        var candidates = fields
            .Where(f => !string.IsNullOrEmpty(f.Value) && f.Value.Any(c => c > 0x7F))
            .ToArray();

        if (candidates.Length == 0) return new List<string>();

        var connection = context.Database.GetDbConnection();
        var openedHere = connection.State != ConnectionState.Open;
        if (openedHere) await context.Database.OpenConnectionAsync();

        try
        {
            using var command = connection.CreateCommand();

            var selects = new List<string>(candidates.Length);
            for (var i = 0; i < candidates.Length; i++)
            {
                var parameter = command.CreateParameter();
                parameter.ParameterName = "@value" + i;
                parameter.Value = candidates[i].Value!;
                command.Parameters.Add(parameter);

                // The parameter is NVARCHAR, so SQL Server receives the original text. Converting
                // it to VARCHAR here is the same conversion a VARCHAR column/procedure would do.
                selects.Add($"CONVERT(nvarchar(max), CONVERT(varchar(max), @value{i}))");
            }

            command.CommandText = "SELECT " + string.Join(", ", selects);

            using var reader = await command.ExecuteReaderAsync();
            if (!await reader.ReadAsync()) return new List<string>();

            var unsupported = new List<string>();
            for (var i = 0; i < candidates.Length; i++)
            {
                var roundTripped = reader.IsDBNull(i) ? null : reader.GetString(i);
                if (!string.Equals(roundTripped, candidates[i].Value, StringComparison.Ordinal))
                    unsupported.Add(candidates[i].Label);
            }

            return unsupported;
        }
        finally
        {
            if (openedHere) await context.Database.CloseConnectionAsync();
        }
    }

    public static void AddErrors(ModelStateDictionary modelState, IEnumerable<string> labels)
    {
        foreach (var label in labels)
        {
            modelState.AddModelError(string.Empty,
                $"{label} contains characters that this system cannot store. Please use Latin letters only (accented letters such as \u00fc or \u00e9 are fine).");
        }
    }
}
