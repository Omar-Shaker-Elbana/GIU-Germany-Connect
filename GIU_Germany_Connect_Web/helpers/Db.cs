using System.Data;
using System.Data.Common;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Helpers;

// Small parameterised-ADO.NET helper for the portal pages. Every value travels as a SQL parameter,
// never as part of the SQL text.
public static class Db
{
    private static object Normalise(object? value) => value switch
    {
        null => DBNull.Value,
        DateOnly d => d.ToDateTime(TimeOnly.MinValue),
        TimeOnly t => t.ToTimeSpan(),
        _ => value
    };

    private static async Task<T> RunAsync<T>(
        GIUGermanyConnectContext context, string sql, CommandType type,
        (string Name, object? Value)[] parameters, Func<DbCommand, Task<T>> work)
    {
        var connection = context.Database.GetDbConnection();
        await context.Database.OpenConnectionAsync();
        try
        {
            await using var command = connection.CreateCommand();
            command.CommandText = sql;
            command.CommandType = type;
            foreach (var (name, value) in parameters)
            {
                var parameter = command.CreateParameter();
                parameter.ParameterName = name.StartsWith('@') ? name : "@" + name;
                parameter.Value = Normalise(value);
                command.Parameters.Add(parameter);
            }
            return await work(command);
        }
        finally
        {
            await context.Database.CloseConnectionAsync();
        }
    }

    private static async Task<ResultSet> ReadAsync(DbCommand command)
    {
        var result = new ResultSet();
        await using var reader = await command.ExecuteReaderAsync();
        for (var i = 0; i < reader.FieldCount; i++) result.Columns.Add(reader.GetName(i));
        while (await reader.ReadAsync())
        {
            var row = new object?[reader.FieldCount];
            for (var i = 0; i < row.Length; i++) row[i] = reader.IsDBNull(i) ? null : reader.GetValue(i);
            result.Rows.Add(row);
        }
        return result;
    }

    // SELECT ... returning every column.
    public static Task<ResultSet> QueryAsync(GIUGermanyConnectContext context, string sql, params (string, object?)[] parameters) =>
        RunAsync(context, sql, CommandType.Text, parameters, ReadAsync);

    // EXEC a stored procedure that returns a result set (a confirmation message, for example).
    public static Task<ResultSet> ProcQueryAsync(GIUGermanyConnectContext context, string procedure, params (string, object?)[] parameters) =>
        RunAsync(context, procedure, CommandType.StoredProcedure, parameters, ReadAsync);

    // EXEC a stored procedure and ignore anything it returns.
    public static Task ProcAsync(GIUGermanyConnectContext context, string procedure, params (string, object?)[] parameters) =>
        RunAsync(context, procedure, CommandType.StoredProcedure, parameters, async c => await c.ExecuteNonQueryAsync());

    public static async Task<T?> ScalarAsync<T>(GIUGermanyConnectContext context, string sql, params (string, object?)[] parameters)
    {
        var value = await RunAsync(context, sql, CommandType.Text, parameters, c => c.ExecuteScalarAsync());
        if (value == null || value == DBNull.Value) return default;
        var target = Nullable.GetUnderlyingType(typeof(T)) ?? typeof(T);
        return (T)Convert.ChangeType(value, target, System.Globalization.CultureInfo.InvariantCulture);
    }

    public static async Task<bool> ExistsAsync(GIUGermanyConnectContext context, string sql, params (string, object?)[] parameters) =>
        await ScalarAsync<int>(context, "SELECT CASE WHEN EXISTS (" + sql + ") THEN 1 ELSE 0 END", parameters) == 1;

    // First column = value, second column = text.
    public static async Task<List<SelectListItem>> OptionsAsync(GIUGermanyConnectContext context, string sql, params (string, object?)[] parameters)
    {
        var rows = await QueryAsync(context, sql, parameters);
        return rows.Rows.Select(r => new SelectListItem(r[1]?.ToString() ?? "", r[0]?.ToString() ?? "")).ToList();
    }
}
