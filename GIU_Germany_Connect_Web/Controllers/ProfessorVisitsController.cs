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

    public ProfessorVisitsController(GIUGermanyConnectContext context, ILogger<ProfessorVisitsController> logger)
    {
        _context = context;
        _logger = logger;
    }

    private string? GetRole() => HttpContext.Session.GetString(DevSession.Role);
    private int? GetPersonId() => HttpContext.Session.GetInt32(DevSession.PersonId);

    private bool IsCoordinatorOrAdmin()
    {
        var role = GetRole();
        return role == DevSession.RoleCoordinator
            || role == DevSession.RoleGiuAcademic
            || role == DevSession.RoleAdmin;
    }

    private bool IsPartnerProfessor() => GetRole() == DevSession.RolePartnerProfessor;

    private IActionResult RedirectToLogin() =>
        RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });

    // GET: /ProfessorVisits
    public async Task<IActionResult> Index(DateTime? startDate, DateTime? endDate)
    {
        var role = GetRole();
        var personId = GetPersonId();
        if (string.IsNullOrEmpty(role) || personId == null) return RedirectToLogin();

        var query = _context.ProfessorVisits
            .AsNoTracking()
            .Include(v => v.PartnerProf).ThenInclude(p => p!.Person)
            .Include(v => v.HostFaculty)
            .Include(v => v.Coordinator).ThenInclude(c => c!.Person)
            .Include(v => v.Agreement)
            .AsQueryable();

        // Partner Professor sees their own visits; Coordinator sees coordinated or all visits
        if (IsPartnerProfessor())
        {
            query = query.Where(v => v.PartnerProfId == personId.Value);
        }

        var visits = await query.OrderByDescending(v => v.VisitId).ToListAsync();

        // Optional period search using dbo.ViewVisitsInPeriod(@start_date, @end_date)
        var periodVisits = new List<VisitPeriodRow>();
        if (startDate.HasValue && endDate.HasValue)
        {
            var conn = _context.Database.GetDbConnection();
            await _context.Database.OpenConnectionAsync();
            try
            {
                using var cmd = conn.CreateCommand();
                cmd.CommandText = "SELECT * FROM dbo.ViewVisitsInPeriod(@start_date, @end_date)";
                cmd.Parameters.Add(new SqlParameter("@start_date", startDate.Value.Date));
                cmd.Parameters.Add(new SqlParameter("@end_date", endDate.Value.Date));
                using var r = await cmd.ExecuteReaderAsync();
                while (await r.ReadAsync())
                {
                    periodVisits.Add(new VisitPeriodRow
                    {
                        Professor = r["Professor"]?.ToString() ?? "",
                        University = r["University"]?.ToString() ?? "",
                        HostFaculty = r["HostFaculty"]?.ToString() ?? "",
                        StartDate = Convert.ToDateTime(r["start_date"]),
                        EndDate = Convert.ToDateTime(r["end_date"]),
                        Status = r["status"]?.ToString() ?? "",
                        NumberOfAgendaItems = Convert.ToInt32(r["NumberOfAgendaItems"])
                    });
                }
            }
            finally
            {
                await _context.Database.CloseConnectionAsync();
            }
        }

        ViewBag.IsCoordinator = IsCoordinatorOrAdmin();
        ViewBag.IsPartnerProf = IsPartnerProfessor();
        ViewBag.StartDate = startDate?.ToString("yyyy-MM-dd");
        ViewBag.EndDate = endDate?.ToString("yyyy-MM-dd");
        ViewBag.PeriodVisits = periodVisits;

        return View(visits);
    }

    // GET: /ProfessorVisits/Details/5
    public async Task<IActionResult> Details(int? id)
    {
        if (string.IsNullOrEmpty(GetRole())) return RedirectToLogin();
        if (id == null) return NotFound();

        var visit = await _context.ProfessorVisits
            .AsNoTracking()
            .Include(v => v.PartnerProf).ThenInclude(p => p!.Person)
            .Include(v => v.HostFaculty)
            .Include(v => v.Coordinator).ThenInclude(c => c!.Person)
            .Include(v => v.Agreement)
            .Include(v => v.VisitOutcomes)
            .FirstOrDefaultAsync(v => v.VisitId == id);

        if (visit == null) return NotFound();

        // Read agenda using dbo.ViewVisitAgenda(@visit_id)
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

        var vm = new VisitDetailsViewModel
        {
            Visit = visit,
            AgendaItems = agenda,
            Outcomes = visit.VisitOutcomes.Select(o => o.Outcome).ToList()
        };

        ViewBag.IsCoordinator = IsCoordinatorOrAdmin();
        return View(vm);
    }

    // GET: /ProfessorVisits/Schedule (Coordinator schedules a visit)
    public async Task<IActionResult> Schedule()
    {
        if (!IsCoordinatorOrAdmin()) return RedirectToLogin();

        await PopulateVisitLookups();
        return View(new ScheduleVisitViewModel());
    }

    // POST: /ProfessorVisits/Schedule
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Schedule(ScheduleVisitViewModel model)
    {
        if (!IsCoordinatorOrAdmin()) return RedirectToLogin();

        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "End date cannot be earlier than start date.");

        var coordId = model.CoordinatorId ?? GetPersonId() ?? 0;

        if (ModelState.IsValid)
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.ScheduleProfessorVisit {model.PartnerProfId}, {model.HostFacultyId}, {coordId}, {model.AgreementId}, {model.StartDate}, {model.EndDate}, {model.Purpose}, {model.TravelArr ?? ""}, {model.AccommodationArr ?? ""}");

                TempData["StatusMessage"] = "Professor visit scheduled successfully.";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException ex)
            {
                SqlErrorHelper.LogUnexpected(_logger, ex, "ScheduleProfessorVisit");
                ModelState.AddModelError(string.Empty, SqlErrorHelper.Describe(ex,
                    "Duplicate visit record.",
                    "Invalid Partner Professor, Faculty, Coordinator, or Agreement reference."));
            }
        }

        await PopulateVisitLookups();
        return View(model);
    }

    // GET: /ProfessorVisits/RequestVisit (Partner Professor requests a visit)
    public async Task<IActionResult> RequestVisit()
    {
        if (!IsPartnerProfessor()) return RedirectToLogin();

        await PopulateVisitLookups();
        return View(new RequestVisitViewModel());
    }

    // POST: /ProfessorVisits/RequestVisit
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> RequestVisit(RequestVisitViewModel model)
    {
        if (!IsPartnerProfessor()) return RedirectToLogin();

        var partnerProfId = GetPersonId()!.Value;

        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "End date cannot be earlier than start date.");

        if (ModelState.IsValid)
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.RequestVisit {partnerProfId}, {model.AgreementId}, {model.HostFacultyId}, {model.StartDate}, {model.EndDate}, {model.Purpose}");

                TempData["StatusMessage"] = "Visit request submitted successfully (Pending coordinator approval).";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException ex)
            {
                SqlErrorHelper.LogUnexpected(_logger, ex, "RequestVisit");
                ModelState.AddModelError(string.Empty, SqlErrorHelper.Describe(ex,
                    "Duplicate visit request.",
                    "Invalid Agreement or Host Faculty selection."));
            }
        }

        await PopulateVisitLookups();
        return View(model);
    }

    // POST: /ProfessorVisits/AddAgendaItem
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddAgendaItem(int visitId, string activityType, string title, DateTime dateTime, string location, string audience)
    {
        if (!IsCoordinatorOrAdmin()) return RedirectToLogin();

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"EXEC dbo.AddAgendaItem {visitId}, {activityType}, {title}, {dateTime}, {location}, {audience}");
            TempData["StatusMessage"] = "Agenda item added.";
        }
        catch (SqlException ex)
        {
            TempData["ErrorMessage"] = SqlErrorHelper.Describe(ex, "Duplicate agenda item.", "Invalid agenda details.");
        }

        return RedirectToAction(nameof(Details), new { id = visitId });
    }

    // POST: /ProfessorVisits/NotifyAgenda
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> NotifyAgenda(int visitId)
    {
        if (!IsCoordinatorOrAdmin()) return RedirectToLogin();

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.NotifyVisitAgenda {visitId}");
            TempData["StatusMessage"] = "Notifications sent to visiting professor and coordinator.";
        }
        catch (SqlException ex)
        {
            TempData["ErrorMessage"] = SqlErrorHelper.Describe(ex, "", "Could not send visit notifications.");
        }

        return RedirectToAction(nameof(Details), new { id = visitId });
    }

    // POST: /ProfessorVisits/UpdateStatus
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateStatus(int visitId, string status)
    {
        if (!IsCoordinatorOrAdmin()) return RedirectToLogin();

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.UpdateVisitStatus {visitId}, {status}");
            TempData["StatusMessage"] = $"Visit status updated to '{status}'.";
        }
        catch (SqlException ex)
        {
            TempData["ErrorMessage"] = SqlErrorHelper.Describe(ex, "", "Invalid visit status.");
        }

        return RedirectToAction(nameof(Details), new { id = visitId });
    }

    // POST: /ProfessorVisits/CompleteVisit
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CompleteVisit(int visitId, string followUpReport)
    {
        if (!IsCoordinatorOrAdmin()) return RedirectToLogin();

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"EXEC dbo.CompleteProfessorVisit {visitId}, {followUpReport}");
            TempData["StatusMessage"] = "Visit marked as Completed with follow-up report.";
        }
        catch (SqlException ex)
        {
            TempData["ErrorMessage"] = SqlErrorHelper.Describe(ex, "", "Could not complete visit.");
        }

        return RedirectToAction(nameof(Details), new { id = visitId });
    }

    // POST: /ProfessorVisits/AddOutcome
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddOutcome(int visitId, string outcome)
    {
        if (!IsCoordinatorOrAdmin()) return RedirectToLogin();

        if (!string.IsNullOrWhiteSpace(outcome))
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.AddVisitOutcome {visitId}, {outcome.Trim()}");
                TempData["StatusMessage"] = "Visit outcome recorded.";
            }
            catch (SqlException ex)
            {
                TempData["ErrorMessage"] = SqlErrorHelper.Describe(ex,
                    "This outcome is already recorded for this visit.",
                    "Invalid outcome value.");
            }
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
                Label = p.Title + " " + p.Person.FullName + " (" + (p.Pdept != null && p.Pdept.PartnerUni != null ? p.Pdept.PartnerUni.Uni.Name : "Partner") + ")"
            })
            .ToListAsync();

        var faculties = await _context.Faculties.AsNoTracking().OrderBy(f => f.Name).ToListAsync();
        var agreements = await _context.CooperationAgreements
            .AsNoTracking()
            .Where(a => a.Status == "Active")
            .OrderBy(a => a.Title)
            .ToListAsync();

        var academics = await _context.GiuAcademics
            .AsNoTracking()
            .Include(a => a.Person)
            .OrderBy(a => a.Person.FullName)
            .Select(a => new { a.PersonId, a.Person.FullName })
            .ToListAsync();

        ViewBag.PartnerProfessors = new SelectList(profs, "PersonId", "Label");
        ViewBag.Faculties = new SelectList(faculties, "FacultyId", "Name");
        ViewBag.Agreements = new SelectList(agreements, "AgreementId", "Title");
        ViewBag.Coordinators = new SelectList(academics, "PersonId", "FullName", GetPersonId());
    }
}