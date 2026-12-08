using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class ProfessorVisitsController : Controller
{
    private readonly GIUGermanyConnectContext _context;
    private readonly ILogger<ProfessorVisitsController> _logger;

    private static readonly string[] AllowedVisitStatuses = { "Pending", "Scheduled", "Completed", "Cancelled" };

    public ProfessorVisitsController(GIUGermanyConnectContext context, ILogger<ProfessorVisitsController> logger)
    {
        _context = context;
        _logger = logger;
    }

    private string? GetRole() => HttpContext.Session.GetString(DevSession.Role);
    private int? GetPersonId() => HttpContext.Session.GetInt32(DevSession.PersonId);
    private bool IsLoggedIn() => !string.IsNullOrEmpty(GetRole()) && GetPersonId().HasValue;
    private bool IsCoordinator() => GetRole() == DevSession.RoleCoordinator;
    private bool IsPartnerProfessor() => GetRole() is "PartnerProfessor" or "Partner Professor" or "TopicProvider";

    private IActionResult RedirectToLogin() =>
        RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });

    private IActionResult ForbiddenResponse() =>
        StatusCode(StatusCodes.Status403Forbidden, "Access denied: You are not authorized to access this visit or page.");

    // GET: /ProfessorVisits
    public async Task<IActionResult> Index(DateTime? startDate, DateTime? endDate)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator() && !IsPartnerProfessor()) return ForbiddenResponse();

        var personId = GetPersonId()!.Value;
        ViewBag.IsCoordinator = IsCoordinator();
        ViewBag.IsPartnerProf = IsPartnerProfessor();

        if (IsPartnerProfessor())
        {
            var myVisits = await _context.ProfessorVisits
                .AsNoTracking()
                .Include(v => v.HostFaculty)
                .Include(v => v.Coordinator).ThenInclude(c => c!.Person)
                .Include(v => v.Agreement)
                .Where(v => v.PartnerProfId == personId)
                .OrderByDescending(v => v.VisitId)
                .ToListAsync();

            return View("ProfessorIndex", myVisits);
        }

        // Coordinator: use dbo.ViewMyCoordinatedVisits(@coordinator_id)
        var coordinatedVisits = new List<CoordinatedVisitRow>();
        var periodVisits = new List<VisitPeriodRow>();

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using (var cmd = conn.CreateCommand())
            {
                cmd.CommandText = "SELECT * FROM dbo.ViewMyCoordinatedVisits(@coordinator_id) ORDER BY start_date DESC";
                cmd.Parameters.Add(new SqlParameter("@coordinator_id", personId));
                using var r = await cmd.ExecuteReaderAsync();
                while (await r.ReadAsync())
                {
                    coordinatedVisits.Add(new CoordinatedVisitRow
                    {
                        VisitId = Convert.ToInt32(r["visit_id"]),
                        VisitingProfessor = r["visiting_professor"]?.ToString() ?? "",
                        StartDate = Convert.ToDateTime(r["start_date"]),
                        EndDate = Convert.ToDateTime(r["end_date"]),
                        Status = r["Status"]?.ToString() ?? "",
                        NumberOfAgendaItems = Convert.ToInt32(r["NumberOfAgendaItems"])
                    });
                }
            }

            if (startDate.HasValue && endDate.HasValue)
            {
                if (endDate.Value.Date < startDate.Value.Date)
                {
                    ViewBag.ErrorMessage = "End date cannot be earlier than start date. Select a valid date range.";
                }
                else
                {
                    using var periodCmd = conn.CreateCommand();
                    periodCmd.CommandText = "SELECT * FROM dbo.ViewVisitsInPeriod(@start_date, @end_date)";
                    periodCmd.Parameters.Add(new SqlParameter("@start_date", startDate.Value.Date));
                    periodCmd.Parameters.Add(new SqlParameter("@end_date", endDate.Value.Date));
                    using var pr = await periodCmd.ExecuteReaderAsync();
                    while (await pr.ReadAsync())
                    {
                        periodVisits.Add(new VisitPeriodRow
                        {
                            Professor = pr["Professor"]?.ToString() ?? "",
                            University = pr["University"]?.ToString() ?? "",
                            HostFaculty = pr["HostFaculty"]?.ToString() ?? "",
                            StartDate = Convert.ToDateTime(pr["start_date"]),
                            EndDate = Convert.ToDateTime(pr["end_date"]),
                            Status = pr["status"]?.ToString() ?? "",
                            NumberOfAgendaItems = Convert.ToInt32(pr["NumberOfAgendaItems"])
                        });
                    }
                }
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.StartDate = startDate?.ToString("yyyy-MM-dd");
        ViewBag.EndDate = endDate?.ToString("yyyy-MM-dd");
        ViewBag.PeriodVisits = periodVisits;
        ViewBag.AllowedStatuses = AllowedVisitStatuses;

        return View(coordinatedVisits);
    }

    // GET: /ProfessorVisits/Details/5
    public async Task<IActionResult> Details(int? id)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator() && !IsPartnerProfessor()) return ForbiddenResponse();
        if (id == null) return NotFound();

        var personId = GetPersonId()!.Value;

        var visit = await _context.ProfessorVisits
            .AsNoTracking()
            .Include(v => v.PartnerProf).ThenInclude(p => p!.Person)
            .Include(v => v.HostFaculty)
            .Include(v => v.Coordinator).ThenInclude(c => c!.Person)
            .Include(v => v.Agreement)
            .FirstOrDefaultAsync(v => v.VisitId == id.Value);

        if (visit == null) return NotFound();

        // Ownership / Authorization check (prevents IDOR)
        if (IsPartnerProfessor() && visit.PartnerProfId != personId)
            return ForbiddenResponse();

        if (IsCoordinator() && visit.CoordinatorId != personId)
            return ForbiddenResponse();

        var agenda = new List<AgendaItem>();
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "SELECT * FROM dbo.ViewVisitAgenda(@visit_id)";
            cmd.Parameters.Add(new SqlParameter("@visit_id", id.Value));
            using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync())
            {
                agenda.Add(new AgendaItem
                {
                    VisitId = Convert.ToInt32(r["visit_id"]),
                    SeqNo = Convert.ToInt32(r["seq_no"]),
                    ActivityType = r["activity_type"]?.ToString(),
                    Title = r["title"]?.ToString(),
                    DateTime = r["date_time"] == DBNull.Value ? null : Convert.ToDateTime(r["date_time"]),
                    Location = r["location"]?.ToString(),
                    Audience = r["audience"]?.ToString()
                });
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.IsCoordinator = IsCoordinator();
        ViewBag.AllowedStatuses = new SelectList(AllowedVisitStatuses, visit.Status);

        return View(new VisitDetailsViewModel
        {
            Visit = visit,
            AgendaItems = agenda
        });
    }

    // GET: /ProfessorVisits/Schedule (Coordinator only)
    public async Task<IActionResult> Schedule()
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        await PopulateVisitLookups();
        return View(new ScheduleVisitViewModel());
    }

    // POST: /ProfessorVisits/Schedule
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Schedule(ScheduleVisitViewModel model)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "End date cannot be earlier than start date. Choose an end date on or after the start date.");

        if (model.StartDate.Date < DateTime.Today)
            ModelState.AddModelError(nameof(model.StartDate), "Start date cannot be in the past. Choose today or a future date.");

        var agreement = await _context.CooperationAgreements
            .AsNoTracking()
            .FirstOrDefaultAsync(a => a.AgreementId == model.AgreementId);

        if (agreement == null || agreement.Status != "Active")
        {
            ModelState.AddModelError(nameof(model.AgreementId), "Selected agreement must exist and be Active.");
        }
        else
        {
            var prof = await _context.PartnerProfessors
                .AsNoTracking()
                .Include(p => p.Pdept)
                .FirstOrDefaultAsync(p => p.PersonId == model.PartnerProfId);

            if (prof == null || prof.Pdept?.PartnerUniId != agreement.PartnerUniId)
            {
                ModelState.AddModelError(nameof(model.PartnerProfId),
                    "Selected professor does not belong to the agreement's partner university. Choose a professor from the matching university.");
            }
        }

        var coordId = GetPersonId()!.Value;

        if (ModelState.IsValid)
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.ScheduleProfessorVisit {model.PartnerProfId}, {model.HostFacultyId}, {coordId}, {model.AgreementId}, {model.StartDate.Date}, {model.EndDate.Date}, {model.Purpose.Trim()}, {model.TravelArr?.Trim() ?? ""}, {model.AccommodationArr?.Trim() ?? ""}");

                TempData["StatusMessage"] = "Professor visit scheduled successfully.";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException ex)
            {
                SqlErrorHelper.LogUnexpected(_logger, ex, "ScheduleProfessorVisit");
                var msg = ex.Number == 50003
                    ? ex.Message
                    : SqlErrorHelper.Describe(ex,
                        "A visit with these exact details already exists.",
                        "Invalid Partner Professor, Host Faculty, or Agreement reference. Check your selections and try again.");
                ModelState.AddModelError(string.Empty, msg);
            }
        }

        await PopulateVisitLookups();
        return View(model);
    }

    // GET: /ProfessorVisits/RequestVisit (Partner Professor only)
    public async Task<IActionResult> RequestVisit()
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsPartnerProfessor()) return ForbiddenResponse();

        await PopulatePartnerProfessorAgreements(GetPersonId()!.Value);
        return View(new RequestVisitViewModel());
    }

    // POST: /ProfessorVisits/RequestVisit
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> RequestVisit(RequestVisitViewModel model)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsPartnerProfessor()) return ForbiddenResponse();

        var partnerProfId = GetPersonId()!.Value;

        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "End date cannot be earlier than start date. Select a valid end date.");

        if (model.StartDate.Date < DateTime.Today)
            ModelState.AddModelError(nameof(model.StartDate), "Start date cannot be in the past. Select today or a future date.");

        if (ModelState.IsValid)
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.RequestVisit {partnerProfId}, {model.AgreementId}, {model.HostFacultyId}, {model.StartDate.Date}, {model.EndDate.Date}, {model.Purpose.Trim()}");

                TempData["StatusMessage"] = "Visit request submitted successfully and is pending coordinator approval.";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException ex)
            {
                SqlErrorHelper.LogUnexpected(_logger, ex, "RequestVisit");
                var msg = ex.Number == 50003
                    ? ex.Message
                    : SqlErrorHelper.Describe(ex,
                        "You already submitted a matching visit request.",
                        "Invalid Agreement or Host Faculty selection. Ensure the agreement belongs to your university and is Active.");
                ModelState.AddModelError(string.Empty, msg);
            }
        }

        await PopulatePartnerProfessorAgreements(partnerProfId);
        return View(model);
    }

    // POST: /ProfessorVisits/AddAgendaItem (Coordinator only)
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddAgendaItem(int visitId, string activityType, string title, DateTime dateTime, string location, string audience)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        var personId = GetPersonId()!.Value;
        var visit = await _context.ProfessorVisits.AsNoTracking().FirstOrDefaultAsync(v => v.VisitId == visitId);

        if (visit == null) return NotFound();
        if (visit.CoordinatorId != personId) return ForbiddenResponse();

        if (string.IsNullOrWhiteSpace(activityType) || string.IsNullOrWhiteSpace(title) ||
            string.IsNullOrWhiteSpace(location) || string.IsNullOrWhiteSpace(audience))
        {
            TempData["ErrorMessage"] = "All agenda item fields (Activity Type, Title, Date/Time, Location, Audience) are required. Fill in all fields and try again.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"EXEC dbo.AddAgendaItem {visitId}, {activityType.Trim()}, {title.Trim()}, {dateTime}, {location.Trim()}, {audience.Trim()}");
            TempData["StatusMessage"] = "Agenda item added successfully.";
        }
        catch (SqlException ex)
        {
            SqlErrorHelper.LogUnexpected(_logger, ex, "AddAgendaItem");
            TempData["ErrorMessage"] = ex.Number == 50003
                ? ex.Message
                : SqlErrorHelper.Describe(ex, "Duplicate agenda item.", "Invalid agenda details. Check the date and fields and try again.");
        }

        return RedirectToAction(nameof(Details), new { id = visitId });
    }

    // POST: /ProfessorVisits/UpdateStatus (Coordinator only)
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateStatus(int visitId, string status)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        var personId = GetPersonId()!.Value;
        var visit = await _context.ProfessorVisits.AsNoTracking().FirstOrDefaultAsync(v => v.VisitId == visitId);

        if (visit == null) return NotFound();
        if (visit.CoordinatorId != personId) return ForbiddenResponse();

        if (!AllowedVisitStatuses.Contains(status))
        {
            TempData["ErrorMessage"] = "Invalid visit status selected. Choose Pending, Scheduled, Completed, or Cancelled.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.UpdateVisitStatus {visitId}, {status}");
            TempData["StatusMessage"] = $"Visit status updated to '{status}'.";
        }
        catch (SqlException ex)
        {
            SqlErrorHelper.LogUnexpected(_logger, ex, "UpdateVisitStatus");
            TempData["ErrorMessage"] = ex.Number == 50003
                ? ex.Message
                : SqlErrorHelper.Describe(ex, "", "Could not update visit status. Verify the status value and try again.");
        }

        return RedirectToAction(nameof(Details), new { id = visitId });
    }

    private async Task PopulateVisitLookups()
    {
        var profs = await _context.PartnerProfessors
            .AsNoTracking()
            .Include(p => p.Person)
            .Include(p => p.Pdept).ThenInclude(d => d!.PartnerUni).ThenInclude(u => u!.Uni)
            .OrderBy(p => p.Person.FullName)
            .Select(p => new
            {
                p.PersonId,
                UniId = p.Pdept != null ? p.Pdept.PartnerUniId : 0,
                Label = p.Title + " " + p.Person.FullName + " (" + (p.Pdept != null && p.Pdept.PartnerUni != null ? p.Pdept.PartnerUni.Uni.Name : "Partner") + ")"
            })
            .ToListAsync();

        var faculties = await _context.Faculties.AsNoTracking().OrderBy(f => f.Name).ToListAsync();

        var agreements = await _context.CooperationAgreements
            .AsNoTracking()
            .Where(a => a.Status == "Active")
            .OrderBy(a => a.Title)
            .Select(a => new { a.AgreementId, a.Title, a.PartnerUniId })
            .ToListAsync();

        ViewBag.PartnerProfessors = new SelectList(profs, "PersonId", "Label");
        ViewBag.Faculties = new SelectList(faculties, "FacultyId", "Name");
        ViewBag.Agreements = new SelectList(agreements, "AgreementId", "Title");
        ViewBag.ProfUniMap = profs.ToDictionary(p => p.PersonId, p => p.UniId);
        ViewBag.AgreementUniMap = agreements.ToDictionary(a => a.AgreementId, a => a.PartnerUniId);
    }

    private async Task PopulatePartnerProfessorAgreements(int partnerProfId)
    {
        var prof = await _context.PartnerProfessors
            .AsNoTracking()
            .Include(p => p.Pdept)
            .FirstOrDefaultAsync(p => p.PersonId == partnerProfId);

        int uniId = prof?.Pdept?.PartnerUniId ?? 0;

        var agreements = await _context.CooperationAgreements
            .AsNoTracking()
            .Where(a => a.Status == "Active" && a.PartnerUniId == uniId)
            .OrderBy(a => a.Title)
            .ToListAsync();

        var faculties = await _context.Faculties.AsNoTracking().OrderBy(f => f.Name).ToListAsync();

        ViewBag.Agreements = new SelectList(agreements, "AgreementId", "Title");
        ViewBag.Faculties = new SelectList(faculties, "FacultyId", "Name");
    }
}