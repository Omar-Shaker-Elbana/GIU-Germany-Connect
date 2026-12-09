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

    private async Task<bool> IsPartnerProfessorAsync()
    {
        var personId = GetPersonId();
        if (!personId.HasValue) return false;
        return await _context.PartnerProfessors
            .AsNoTracking()
            .AnyAsync(p => p.PersonId == personId.Value);
    }

    private IActionResult RedirectToLogin() =>
        RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });

    private IActionResult ForbiddenResponse() =>
        StatusCode(StatusCodes.Status403Forbidden, "Access denied: You are not authorized to access this visit or page.");

    // GET: /ProfessorVisits
    public async Task<IActionResult> Index(DateTime? startDate, DateTime? endDate)
    {
        if (!IsLoggedIn()) return RedirectToLogin();

        bool isCoord = IsCoordinator();
        bool isPartnerProf = await IsPartnerProfessorAsync();

        if (!isCoord && !isPartnerProf) return ForbiddenResponse();

        var personId = GetPersonId()!.Value;
        ViewBag.IsCoordinator = isCoord;
        ViewBag.IsPartnerProf = isPartnerProf;

        if (isPartnerProf && !isCoord)
        {
            var myVisits = await _context.ProfessorVisits
                .AsNoTracking()
                .Include(v => v.HostFaculty)
                .Include(v => v.Coordinator).ThenInclude(c => c!.Person)
                .Include(v => v.Agreement)
                .Where(v => v.PartnerProfId == personId)
                .OrderByDescending(v => v.StartDate)
                .ThenByDescending(v => v.VisitId)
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

            bool hasStart = startDate.HasValue;
            bool hasEnd = endDate.HasValue;

            if (hasStart ^ hasEnd)
            {
                ViewBag.ErrorMessage = "Both Start Date and End Date are required for a period search. Fill in the missing date and click Search Period.";
            }
            else if (hasStart && hasEnd)
            {
                if (endDate!.Value.Date < startDate!.Value.Date)
                {
                    ViewBag.ErrorMessage = "End date cannot be earlier than start date. Select an end date on or after the start date.";
                }
                else
                {
                    using var periodCmd = conn.CreateCommand();
                    periodCmd.CommandText = @"
                        SELECT
                            P.full_name AS Professor,
                            U.name AS University,
                            F.name AS HostFaculty,
                            V.start_date,
                            V.end_date,
                            V.status,
                            (SELECT COUNT(*) FROM dbo.Agenda_Item AI WHERE AI.visit_id = V.visit_id) AS NumberOfAgendaItems
                        FROM dbo.Professor_Visit V
                        INNER JOIN dbo.Person P ON V.partner_prof_id = P.person_id
                        INNER JOIN dbo.Partner_Professor PP ON V.partner_prof_id = PP.person_id
                        INNER JOIN dbo.Partner_Department PD ON PP.pdept_id = PD.pdept_id
                        INNER JOIN dbo.University U ON PD.partner_uni_id = U.uni_id
                        INNER JOIN dbo.Faculty F ON V.host_faculty_id = F.faculty_id
                        WHERE V.coordinator_id = @coordinator_id
                          AND V.start_date <= @end_date
                          AND V.end_date >= @start_date
                        ORDER BY V.start_date ASC";
                    periodCmd.Parameters.Add(new SqlParameter("@start_date", startDate.Value.Date));
                    periodCmd.Parameters.Add(new SqlParameter("@end_date", endDate.Value.Date));
                    periodCmd.Parameters.Add(new SqlParameter("@coordinator_id", personId));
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

                    if (periodVisits.Count == 0)
                    {
                        ViewBag.PeriodMessage = "No visits found in the selected date range. Widen the date range or try different dates.";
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

        bool isCoord = IsCoordinator();
        bool isPartnerProf = await IsPartnerProfessorAsync();
        if (!isCoord && !isPartnerProf) return ForbiddenResponse();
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
        if (isPartnerProf && !isCoord && visit.PartnerProfId != personId)
            return ForbiddenResponse();

        if (isCoord && visit.CoordinatorId != personId)
            return ForbiddenResponse();

        var agenda = new List<AgendaItem>();
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "SELECT * FROM dbo.ViewVisitAgenda(@visit_id) ORDER BY date_time ASC, seq_no ASC";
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

        agenda = agenda
            .OrderBy(a => a.DateTime ?? DateTime.MaxValue)
            .ThenBy(a => a.SeqNo)
            .ToList();

        ViewBag.IsCoordinator = isCoord;
        var statusOptions = AllowedVisitStatuses.ToList();
        if (!string.IsNullOrWhiteSpace(visit.Status) && !statusOptions.Contains(visit.Status))
            statusOptions.Insert(0, visit.Status);
        ViewBag.AllowedStatuses = statusOptions
            .Select(s => new SelectListItem
            {
                Value = s,
                Text = s,
                Selected = string.Equals(s, visit.Status, StringComparison.OrdinalIgnoreCase)
            })
            .ToList();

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

        var today = await DbClock.TodayAsync(_context);
        var todayDateOnly = DateOnly.FromDateTime(today);
        var modelStartDateOnly = DateOnly.FromDateTime(model.StartDate);
        var modelEndDateOnly = DateOnly.FromDateTime(model.EndDate);

        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "End date cannot be earlier than start date. Choose an end date on or after the start date.");

        if (model.StartDate.Date < today)
            ModelState.AddModelError(nameof(model.StartDate), "Start date cannot be in the past. Choose today or a future date.");

        if (!await _context.Faculties.AnyAsync(f => f.FacultyId == model.HostFacultyId))
            ModelState.AddModelError(nameof(model.HostFacultyId), "Selected host faculty does not exist. Choose a faculty from the list.");

        var agreement = await _context.CooperationAgreements
            .AsNoTracking()
            .FirstOrDefaultAsync(a => a.AgreementId == model.AgreementId);

        if (agreement == null || agreement.Status != "Active")
        {
            ModelState.AddModelError(nameof(model.AgreementId), "Selected agreement must exist and be Active.");
        }
        else
        {
            if (agreement.EndDate < todayDateOnly)
            {
                ModelState.AddModelError(nameof(model.AgreementId),
                    $"Selected agreement expired on {agreement.EndDate:yyyy-MM-dd}. Choose a currently active agreement whose end date has not passed.");
            }

            if (modelStartDateOnly < agreement.StartDate || modelEndDateOnly > agreement.EndDate)
            {
                ModelState.AddModelError(nameof(model.StartDate),
                    $"Visit dates must fall within the agreement period ({agreement.StartDate:yyyy-MM-dd} to {agreement.EndDate:yyyy-MM-dd}). Adjust the visit dates and try again.");
            }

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

        bool duplicateExists = await _context.ProfessorVisits
            .AsNoTracking()
            .AnyAsync(v =>
                v.PartnerProfId == model.PartnerProfId &&
                v.AgreementId == model.AgreementId &&
                v.HostFacultyId == model.HostFacultyId &&
                v.StartDate == modelStartDateOnly &&
                v.EndDate == modelEndDateOnly &&
                v.Status != "Cancelled");

        if (duplicateExists)
        {
            ModelState.AddModelError(string.Empty,
                "A visit with the same professor, agreement, host faculty, and dates already exists. Modify the dates or details and try again.");
        }

        var unsupportedText = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
            ("Purpose", model.Purpose),
            ("Travel arrangements", model.TravelArr),
            ("Accommodation arrangements", model.AccommodationArr));
        SqlTextValidator.AddErrors(ModelState, unsupportedText);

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
                        "A visit with these exact details already exists. Change the dates or details and try again.",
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
        if (!await IsPartnerProfessorAsync()) return ForbiddenResponse();

        await PopulatePartnerProfessorAgreements(GetPersonId()!.Value);
        return View(new RequestVisitViewModel());
    }

    // POST: /ProfessorVisits/RequestVisit
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> RequestVisit(RequestVisitViewModel model)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!await IsPartnerProfessorAsync()) return ForbiddenResponse();

        var partnerProfId = GetPersonId()!.Value;
        var today = await DbClock.TodayAsync(_context);
        var todayDateOnly = DateOnly.FromDateTime(today);
        var modelStartDateOnly = DateOnly.FromDateTime(model.StartDate);
        var modelEndDateOnly = DateOnly.FromDateTime(model.EndDate);

        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "End date cannot be earlier than start date. Select a valid end date.");

        if (model.StartDate.Date < today)
            ModelState.AddModelError(nameof(model.StartDate), "Start date cannot be in the past. Select today or a future date.");

        if (!await _context.Faculties.AnyAsync(f => f.FacultyId == model.HostFacultyId))
            ModelState.AddModelError(nameof(model.HostFacultyId), "Selected host faculty does not exist. Choose a faculty from the list.");

        var agreement = await _context.CooperationAgreements
            .AsNoTracking()
            .FirstOrDefaultAsync(a => a.AgreementId == model.AgreementId);

        if (agreement == null || agreement.Status != "Active")
        {
            ModelState.AddModelError(nameof(model.AgreementId), "Selected agreement must exist and be Active.");
        }
        else
        {
            if (agreement.EndDate < todayDateOnly)
            {
                ModelState.AddModelError(nameof(model.AgreementId),
                    $"Selected agreement expired on {agreement.EndDate:yyyy-MM-dd}. Select a currently active agreement whose end date has not passed.");
            }

            if (modelStartDateOnly < agreement.StartDate || modelEndDateOnly > agreement.EndDate)
            {
                ModelState.AddModelError(nameof(model.StartDate),
                    $"Visit dates must fall within the agreement period ({agreement.StartDate:yyyy-MM-dd} to {agreement.EndDate:yyyy-MM-dd}). Adjust the visit dates and try again.");
            }
        }

        bool duplicateRequest = await _context.ProfessorVisits
            .AsNoTracking()
            .AnyAsync(v =>
                v.PartnerProfId == partnerProfId &&
                v.AgreementId == model.AgreementId &&
                v.HostFacultyId == model.HostFacultyId &&
                v.StartDate == modelStartDateOnly &&
                v.EndDate == modelEndDateOnly &&
                v.Status != "Cancelled");

        if (duplicateRequest)
        {
            ModelState.AddModelError(string.Empty,
                "A visit request with the same agreement, host faculty, and dates already exists. Choose different dates or details and try again.");
        }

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
                        "You already submitted a matching visit request. Choose different dates or details and try again.",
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
    public async Task<IActionResult> AddAgendaItem(int visitId, string activityType, string title, DateTime? dateTime, string location, string audience)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        var personId = GetPersonId()!.Value;
        var visit = await _context.ProfessorVisits.AsNoTracking().FirstOrDefaultAsync(v => v.VisitId == visitId);

        if (visit == null) return NotFound();
        if (visit.CoordinatorId != personId) return ForbiddenResponse();

        if (string.Equals(visit.Status, "Cancelled", StringComparison.OrdinalIgnoreCase))
        {
            TempData["ErrorMessage"] = "Agenda items cannot be added to a cancelled visit.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }

        if (string.Equals(visit.Status, "Completed", StringComparison.OrdinalIgnoreCase))
        {
            TempData["ErrorMessage"] = "Agenda items cannot be added to a completed visit.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }
        if (string.IsNullOrWhiteSpace(activityType) || string.IsNullOrWhiteSpace(title) ||
            string.IsNullOrWhiteSpace(location) || string.IsNullOrWhiteSpace(audience))
        {
            TempData["ErrorMessage"] = "All agenda item fields (Activity Type, Title, Date/Time, Location, Audience) are required. Fill in all fields and try again.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }

        // A missing date/time would otherwise bind to year 0001 and fail inside SQL Server with a generic error.
        if (!dateTime.HasValue || dateTime.Value.Year < 1900)
        {
            TempData["ErrorMessage"] = "Date & Time is required. Enter a valid date and time for the activity.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }

        if (activityType.Trim().Length > 50 || title.Trim().Length > 200 ||
            location.Trim().Length > 100 || audience.Trim().Length > 100)
        {
            TempData["ErrorMessage"] = "One of the agenda fields is too long (maximum: activity type 50, title 200, location 100, audience 100 characters). Shorten it and try again.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"EXEC dbo.AddAgendaItem {visitId}, {activityType.Trim()}, {title.Trim()}, {dateTime.Value}, {location.Trim()}, {audience.Trim()}");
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

        // Seeded/legacy statuses (Planned, Confirmed, Requested) are shown on Details but are not
        // valid update targets. Submitting the form unchanged must not be rejected as invalid.
        if (!AllowedVisitStatuses.Contains(status) &&
            string.Equals(visit.Status, status, StringComparison.OrdinalIgnoreCase))
        {
            TempData["StatusMessage"] = $"Visit status is already '{status}'.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }

        if (!AllowedVisitStatuses.Contains(status))
        {
            TempData["ErrorMessage"] = "Invalid visit status selected. Choose Pending, Scheduled, Completed, or Cancelled.";
            return RedirectToAction(nameof(Details), new { id = visitId });
        }
                bool isFinal = string.Equals(visit.Status, "Completed", StringComparison.OrdinalIgnoreCase)
                       || string.Equals(visit.Status, "Cancelled", StringComparison.OrdinalIgnoreCase);
        if (isFinal && !string.Equals(visit.Status, status, StringComparison.OrdinalIgnoreCase))
        {
            TempData["ErrorMessage"] = $"Invalid status transition: a {visit.Status} visit cannot be changed to {status}.";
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
        var todayDateOnly = DateOnly.FromDateTime(await DbClock.TodayAsync(_context));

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
            .Where(a => a.Status == "Active" && a.EndDate >= todayDateOnly)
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
        var todayDateOnly = DateOnly.FromDateTime(await DbClock.TodayAsync(_context));

        var prof = await _context.PartnerProfessors
            .AsNoTracking()
            .Include(p => p.Pdept)
            .FirstOrDefaultAsync(p => p.PersonId == partnerProfId);

        int uniId = prof?.Pdept?.PartnerUniId ?? 0;

        var agreements = await _context.CooperationAgreements
            .AsNoTracking()
            .Where(a => a.Status == "Active" && a.EndDate >= todayDateOnly && a.PartnerUniId == uniId)
            .OrderBy(a => a.Title)
            .ToListAsync();

        var faculties = await _context.Faculties.AsNoTracking().OrderBy(f => f.Name).ToListAsync();

        ViewBag.Agreements = new SelectList(agreements, "AgreementId", "Title");
        ViewBag.Faculties = new SelectList(faculties, "FacultyId", "Name");
    }
}