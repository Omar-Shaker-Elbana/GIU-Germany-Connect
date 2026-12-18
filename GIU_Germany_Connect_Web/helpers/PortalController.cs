using System.Data.Common;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.Data.SqlClient;

namespace GIU_Germany_Connect_Web.Helpers;

// Shared plumbing for the portal controllers: role gate, flash messages and SQL error handling.
public abstract class PortalController : Controller
{
    protected readonly GIUGermanyConnectContext Context_;
    protected readonly ILogger Logger_;

    protected PortalController(GIUGermanyConnectContext context, ILogger logger)
    {
        Context_ = context;
        Logger_ = logger;
    }

    protected int? PersonId => HttpContext.Session.GetInt32(DevSession.PersonId);
    protected string? ActiveRole => HttpContext.Session.GetString(DevSession.Role);
    protected int Me => PersonId!.Value;

    // Returns null when the caller may proceed, otherwise the response to send back.
    protected IActionResult? Gate(params string[] roles)
    {
        if (PersonId == null)
            return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });
        if (ActiveRole == null || !roles.Contains(ActiveRole))
            return StatusCode(StatusCodes.Status403Forbidden, "Access denied: this page is not available for your current role.");
        return null;
    }

    protected void Success(string message) => TempData["StatusMessage"] = message;
    protected void Failure(string message) => TempData["ErrorMessage"] = message;

    protected IActionResult Back(string action, object? route, bool ok, string message)
    {
        if (ok) Success(message); else Failure(message);
        return RedirectToAction(action, route);
    }

    // Runs a database change. On success the success message is queued; on a database error a
    // readable explanation is queued instead. Returns true when the change was saved.
    protected async Task<bool> SaveAsync(
        Func<Task> work, string successMessage,
        string duplicateMessage = "That entry already exists.",
        string invalidMessage = "One of the selected items no longer exists. Refresh the page and try again.")
    {
        try
        {
            await work();
            Success(successMessage);
            return true;
        }
        catch (SqlException ex)
        {
            SqlErrorHelper.LogUnexpected(Logger_, ex, ControllerContext.ActionDescriptor.ActionName);
            Failure(SqlErrorHelper.Describe(ex, duplicateMessage, invalidMessage));
        }
        catch (DbException ex)
        {
            Logger_.LogError(ex, "{Action} failed.", ControllerContext.ActionDescriptor.ActionName);
            Failure("The database could not complete the request. Please check your input and try again.");
        }
        return false;
    }

    // Checks lengths of required / optional text and VARCHAR compatibility. Returns an error message or null.
    protected async Task<string?> CheckTextAsync(params (string Label, string? Value, int Max, bool Required)[] fields)
    {
        foreach (var (label, value, max, required) in fields)
        {
            var text = value?.Trim();
            if (string.IsNullOrEmpty(text))
            {
                if (required) return $"{label} is required.";
                continue;
            }
            if (text.Length > max) return $"{label} must be {max} characters or fewer.";
        }
        var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(
            Context_, fields.Select(f => (f.Label, f.Value?.Trim())).ToArray());
        if (unsupported.Count > 0)
            return $"{string.Join(", ", unsupported)} contains characters that this system cannot store. Please use Latin letters only (accented letters such as \u00fc or \u00e9 are fine).";
        return null;
    }

    protected static string? Clean(string? value)
    {
        var text = value?.Trim();
        return string.IsNullOrEmpty(text) ? null : text;
    }

    // "Today" according to SQL Server, the same clock the stored procedures use.
    protected async Task<DateTime> TodayAsync() =>
        (await Db.ScalarAsync<DateTime>(Context_, "SELECT GETDATE()")).Date;

    protected Task<List<SelectListItem>> Options(string sql, params (string, object?)[] ps) =>
        Db.OptionsAsync(Context_, sql, ps);
}
