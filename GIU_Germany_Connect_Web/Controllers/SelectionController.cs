using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Data.SqlClient;
using System.Data;

namespace GIU_Germany_Connect_Web.Controllers;

public class SelectionController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public SelectionController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    private int? PersonId => HttpContext.Session.GetInt32(DevSession.PersonId);
    private bool HasRole(string role) => PersonId.HasValue && HttpContext.Session.GetString(DevSession.Role) == role;

    public async Task<IActionResult> Index(int? id)
    {
        if (!HasRole(DevSession.RoleCoordinator)) return Unauthorized();
        ViewBag.Options = await _context.Opportunities.OrderBy(o => o.Title).ToListAsync();
        if (id == null) return View(new List<ApplicantViewModel>());
        var opportunity = await _context.Opportunities.FindAsync(id.Value);
        if (opportunity == null) return NotFound();
        ViewBag.Selected = opportunity;
        ViewBag.Registered = await _context.Participations.Where(p => p.App.OppId == id)
            .Select(p => p.AppId).ToListAsync();
        var rows = await _context.Database.SqlQuery<ApplicantViewModel>($@"SELECT [application] AS Application, [student_name] AS StudentName, [program] AS Program, [gpa] AS Gpa,
            [application_date] AS ApplicationDate, [status] AS Status, [uploaded_documents] AS UploadedDocuments
            FROM dbo.ViewOpportunityApplications({id})").ToListAsync();
        return View(rows.OrderByDescending(a => a.ApplicationDate).ToList());
    }


    private IActionResult Back(int id, string message, bool success = false)
    {
        TempData[success ? "StatusMessage" : "ErrorMessage"] = message;
        return RedirectToAction(nameof(Index), new { id });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> ScheduleInterview(int id, int appId, DateOnly? date, TimeOnly? time, string? location)
    {
        if (!HasRole(DevSession.RoleCoordinator)) return Unauthorized();
        location = location?.Trim();
        if (string.IsNullOrEmpty(location) || location.Length > 30)
            return Back(id, "Enter a location or meeting mode up to 30 characters.");
        if (date == null || time == null || date.Value.ToDateTime(time.Value) <= DateTime.Now)
            return Back(id, "Choose a future date and time.");

        try
        {
            await using var transaction = await _context.Database.BeginTransactionAsync(IsolationLevel.Serializable);
            var app = await _context.Applications.SingleOrDefaultAsync(a => a.AppId == appId && a.OppId == id);
            if (app == null) return NotFound();
            if (app.Status != "Pending") return Back(id, "Choose a pending application.");
            if (await _context.Interviews.AnyAsync(i => i.App.StudentId == app.StudentId && i.Date == date && i.Time == time))
                return Back(id, "This student already has an interview at that time. Choose another slot.");

            await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.ScheduleInterview {appId}, {date}, {time}, {location}");
            await transaction.CommitAsync();
            return Back(id, "Interview scheduled.", true);
        }
        catch (SqlException)
        {
            return Back(id, "Could not save the interview. Refresh the list and try again.");
        }
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DecideApplication(int id, int appId, string status)
    {
        if (!HasRole(DevSession.RoleCoordinator)) return Unauthorized();
        if (status != "Accepted" && status != "Rejected") return BadRequest();

        try
        {
            await using var transaction = await _context.Database.BeginTransactionAsync(IsolationLevel.Serializable);
            if (!await _context.Applications.AnyAsync(a => a.AppId == appId && a.OppId == id && a.Status == "Pending"))
                return Back(id, "Choose a pending application.");

            await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.DecideApplication {appId}, {status}");
            if (!await _context.Applications.AnyAsync(a => a.AppId == appId && a.Status == status))
                return Back(id, "Decision blocked. Check remaining seats and whether the student already has an accepted thesis.");

            // Let the student know the outcome (inside the same transaction as the decision).
            await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.NotifyApplicationStatus {appId}");

            await transaction.CommitAsync();
            return Back(id, $"Application {status.ToLowerInvariant()}.", true);
        }
        catch (SqlException)
        {
            return Back(id, "Could not save the decision. Refresh the list and try again.");
        }
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateParticipation(int id, int appId, DateOnly? start, DateOnly? end)
    {
        if (!HasRole(DevSession.RoleCoordinator)) return Unauthorized();
        if (start == null || end == null || end < start)
            return Back(id, "Choose both dates with the end on or after the start.");

        try
        {
            await using var transaction = await _context.Database.BeginTransactionAsync(IsolationLevel.Serializable);
            if (!await _context.Applications.AnyAsync(a => a.AppId == appId && a.OppId == id && a.Status == "Accepted"))
                return Back(id, "Accept the application first.");
            if (await _context.Participations.AnyAsync(p => p.AppId == appId))
                return Back(id, "Participation already exists. Refresh the list.");

            await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.CreateParticipation {appId}, {start}, {end}");
            if (!await _context.Participations.AnyAsync(p => p.AppId == appId))
                return Back(id, "No record created. Check the application status.");

            await transaction.CommitAsync();
            return Back(id, "Participation created.", true);
        }
        catch (SqlException)
        {
            return Back(id, "Could not save the participation. Refresh the list and try again.");
        }
    }
}
