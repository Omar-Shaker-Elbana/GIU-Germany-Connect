using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class AgreementsController : Controller
{
    private readonly GIUGermanyConnectContext _context;
    private readonly ILogger<AgreementsController> _logger;

    private static readonly string[] AllowedStatuses = { "Active", "Expired", "Terminated", "Suspended" };

    public AgreementsController(GIUGermanyConnectContext context, ILogger<AgreementsController> logger)
    {
        _context = context;
        _logger = logger;
    }

    private string? GetRole() => HttpContext.Session.GetString(DevSession.Role);
    private int? GetPersonId() => HttpContext.Session.GetInt32(DevSession.PersonId);
    private bool IsLoggedIn() => !string.IsNullOrEmpty(GetRole()) && GetPersonId().HasValue;
    private bool IsCoordinator() => GetRole() == DevSession.RoleCoordinator;

    private IActionResult RedirectToLogin() =>
        RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });

    private IActionResult ForbiddenResponse() =>
        StatusCode(StatusCodes.Status403Forbidden, "Access denied: Only Cooperation Coordinators can access Agreements.");

    private IActionResult NotOwnerResponse() =>
        StatusCode(StatusCodes.Status403Forbidden, "Access denied: Only the coordinator of this agreement can change its status.");

    // The agreement's own coordinator manages it. If that coordinator's account is no longer Active
    // (or none is set), any coordinator may step in so the agreement is never stuck without an owner.
    private async Task<bool> CanManageAgreementAsync(CooperationAgreement agreement)
    {
        var me = GetPersonId();
        if (!me.HasValue) return false;
        if (agreement.CoordinatorId == null || agreement.CoordinatorId == me.Value) return true;

        var ownerIsActive = await _context.People
            .AsNoTracking()
            .AnyAsync(p => p.PersonId == agreement.CoordinatorId.Value && p.AccountStatus == "Active");
        return !ownerIsActive;
    }

    // Nothing else flips an agreement to Expired once its end date passes, so do it before agreements are shown or changed.
    private async Task<int> ExpireLapsedAgreementsAsync()
    {
        var today = await DbClock.TodayAsync(_context);
        return await _context.Database.ExecuteSqlInterpolatedAsync(
            $"UPDATE dbo.Cooperation_Agreement SET status = 'Expired' WHERE status = 'Active' AND end_date < {today}");
    }

    // GET: /Agreements
    public async Task<IActionResult> Index()
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        await ExpireLapsedAgreementsAsync();

        var currentPersonId = GetPersonId()!.Value;
        var agreements = new List<AgreementListRowViewModel>();
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = @"
                SELECT
                    CA.agreement_id,
                    CA.coordinator_id,
                    P.account_status AS coordinator_status,
                    CA.title,
                    CASE
                        WHEN MA.agreement_id IS NOT NULL THEN 'Mobility'
                        WHEN RA.agreement_id IS NOT NULL THEN 'Research'
                        WHEN GM.agreement_id IS NOT NULL THEN 'General MoU'
                        ELSE 'Other'
                    END AS AgreementType,
                    U.name AS PartnerUniversity,
                    P.full_name AS CoordinatorName,
                    CA.start_date,
                    CA.end_date,
                    CA.status
                FROM dbo.Cooperation_Agreement CA
                INNER JOIN dbo.University U ON CA.partner_uni_id = U.uni_id
                INNER JOIN dbo.Person P ON CA.coordinator_id = P.person_id
                LEFT JOIN dbo.Mobility_Agreement MA ON CA.agreement_id = MA.agreement_id
                LEFT JOIN dbo.Research_Agreement RA ON CA.agreement_id = RA.agreement_id
                LEFT JOIN dbo.General_MoU GM ON CA.agreement_id = GM.agreement_id
                ORDER BY CA.agreement_id DESC";

            using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync())
            {
                var rowCoordinatorId = Convert.ToInt32(r["coordinator_id"]);
                var rowCoordinatorStatus = r["coordinator_status"]?.ToString();

                agreements.Add(new AgreementListRowViewModel
                {
                    AgreementId = Convert.ToInt32(r["agreement_id"]),
                    CanManage = rowCoordinatorId == currentPersonId || rowCoordinatorStatus != "Active",
                    Title = r["title"]?.ToString() ?? "",
                    AgreementType = r["AgreementType"]?.ToString() ?? "",
                    PartnerUniversity = r["PartnerUniversity"]?.ToString() ?? "",
                    CoordinatorName = r["CoordinatorName"]?.ToString() ?? "",
                    StartDate = Convert.ToDateTime(r["start_date"]),
                    EndDate = Convert.ToDateTime(r["end_date"]),
                    Status = r["status"]?.ToString() ?? ""
                });
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        return View(agreements);
    }

    // GET: /Agreements/Create
    public async Task<IActionResult> Create()
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        await PopulatePartnerUniversities();
        return View(new CreateMobilityAgreementViewModel());
    }

    // POST: /Agreements/Create
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CreateMobilityAgreementViewModel model)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "End date cannot be earlier than start date. Select a valid end date.");

        if (model.EndDate.Date < await DbClock.TodayAsync(_context))
            ModelState.AddModelError(nameof(model.EndDate), "End date has already passed. An agreement must end today or later.");

        if (model.SeatQuota <= 0)
            ModelState.AddModelError(nameof(model.SeatQuota), "Seat quota must be greater than 0. Enter a positive integer.");

        var validUniIds = await GetPartnerUniversityIds();
        if (!validUniIds.Contains(model.PartnerUniId))
            ModelState.AddModelError(nameof(model.PartnerUniId), "Selected partner university does not exist. Choose one from the dropdown.");

        var unsupportedText = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
            ("Title", model.Title),
            ("Scope", model.Scope),
            ("Exchange terms", model.ExchangeTerms),
            ("Double degree terms", model.DoubleDegreeTerms),
            ("Tuition arrangement", model.TuitionArrangement));
        SqlTextValidator.AddErrors(ModelState, unsupportedText);

        var coordinatorId = GetPersonId()!.Value;

        if (ModelState.IsValid)
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.CreateMobilityAgreement {model.Title.Trim()}, {model.Scope.Trim()}, {model.StartDate.Date}, {model.EndDate.Date}, {model.PartnerUniId}, {coordinatorId}, {model.ExchangeTerms?.Trim() ?? ""}, {model.DoubleDegreeTerms?.Trim() ?? ""}, {model.SeatQuota}, {model.TuitionArrangement?.Trim() ?? ""}");

                TempData["StatusMessage"] = $"Mobility agreement '{model.Title.Trim()}' created successfully.";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException ex)
            {
                SqlErrorHelper.LogUnexpected(_logger, ex, "CreateMobilityAgreement");
                var msg = ex.Number == 50003
                    ? ex.Message
                    : SqlErrorHelper.Describe(ex,
                        "The agreement could not be saved because it conflicts with existing data. Check the details and try again.",
                        "Invalid partner university or coordinator reference. Verify your selection and try again.");
                ModelState.AddModelError(string.Empty, msg);
            }
        }

        await PopulatePartnerUniversities();
        return View(model);
    }

    // GET: /Agreements/UpdateStatus/5
    public async Task<IActionResult> UpdateStatus(int? id)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();
        if (id == null) return NotFound();

        await ExpireLapsedAgreementsAsync();

        var agreement = await _context.CooperationAgreements
            .AsNoTracking()
            .FirstOrDefaultAsync(a => a.AgreementId == id.Value);

        if (agreement == null) return NotFound();
        if (!await CanManageAgreementAsync(agreement)) return NotOwnerResponse();

        ViewBag.AllowedStatuses = new SelectList(AllowedStatuses, agreement.Status);
        return View(new UpdateAgreementStatusViewModel
        {
            AgreementId = agreement.AgreementId,
            Title = agreement.Title ?? "",
            CurrentStatus = agreement.Status ?? "",
            NewStatus = agreement.Status ?? "Active"
        });
    }

    // POST: /Agreements/UpdateStatus
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateStatus(UpdateAgreementStatusViewModel model)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        var targetAgreement = await _context.CooperationAgreements
            .AsNoTracking()
            .FirstOrDefaultAsync(a => a.AgreementId == model.AgreementId);

        if (targetAgreement == null) return NotFound();
        if (!await CanManageAgreementAsync(targetAgreement)) return NotOwnerResponse();

        if (!AllowedStatuses.Contains(model.NewStatus))
        {
            ModelState.AddModelError(nameof(model.NewStatus),
                "Invalid status selected. Choose Active, Expired, Terminated, or Suspended.");
        }

        if (ModelState.IsValid)
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.UpdateAgreementStatus {model.AgreementId}, {model.NewStatus}");

                TempData["StatusMessage"] = $"Agreement status updated to '{model.NewStatus}'.";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException ex)
            {
                SqlErrorHelper.LogUnexpected(_logger, ex, "UpdateAgreementStatus");
                var msg = ex.Number == 50003
                    ? ex.Message
                    : SqlErrorHelper.Describe(ex, "", "Could not update agreement status. Verify the agreement exists and choose a valid status.");
                ModelState.AddModelError(string.Empty, msg);
            }
        }

        ViewBag.AllowedStatuses = new SelectList(AllowedStatuses, model.NewStatus);
        return View(model);
    }

    // GET: /Agreements/Expiring
    public async Task<IActionResult> Expiring(int? daysAhead)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        int days = daysAhead ?? 30;
        var results = new List<ExpiringAgreementRow>();

        if (days < 0)
        {
            ViewBag.ErrorMessage = "Days ahead cannot be negative. Enter 0 or a positive number of days (e.g., 30).";
            ViewBag.DaysAhead = days;
            return View(results);
        }

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            var today = await DbClock.TodayAsync(_context);
            cmd.CommandText = @"
                SELECT
                    CA.agreement_id,
                    CA.title AS Agreement,
                    U.name AS PartnerUniversity,
                    CASE
                        WHEN MA.agreement_id IS NOT NULL THEN 'Mobility'
                        WHEN RA.agreement_id IS NOT NULL THEN 'Research'
                        WHEN GM.agreement_id IS NOT NULL THEN 'General MoU'
                        ELSE 'Other'
                    END AS Type,
                    CA.end_date AS EndDate,
                    DATEDIFF(day, @today, CA.end_date) AS DaysRemaining
                FROM dbo.Cooperation_Agreement CA
                INNER JOIN dbo.University U ON CA.partner_uni_id = U.uni_id
                LEFT JOIN dbo.Mobility_Agreement MA ON CA.agreement_id = MA.agreement_id
                LEFT JOIN dbo.Research_Agreement RA ON CA.agreement_id = RA.agreement_id
                LEFT JOIN dbo.General_MoU GM ON CA.agreement_id = GM.agreement_id
                WHERE CA.status = 'Active'
                  AND DATEDIFF(day, @today, CA.end_date) BETWEEN 0 AND @days_ahead
                ORDER BY DaysRemaining ASC, CA.agreement_id ASC";
            cmd.Parameters.Add(new SqlParameter("@today", today));
            cmd.Parameters.Add(new SqlParameter("@days_ahead", days));

            using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync())
            {
                results.Add(new ExpiringAgreementRow
                {
                    AgreementId = Convert.ToInt32(r["agreement_id"]),
                    Agreement = r["Agreement"]?.ToString() ?? "",
                    PartnerUniversity = r["PartnerUniversity"]?.ToString() ?? "",
                    Type = r["Type"]?.ToString() ?? "",
                    EndDate = Convert.ToDateTime(r["EndDate"]),
                    DaysRemaining = Convert.ToInt32(r["DaysRemaining"])
                });
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.DaysAhead = days;
        return View(results);
    }

    // GET: /Agreements/PartnerHistory
    public async Task<IActionResult> PartnerHistory(int? partnerUniId)
    {
        if (!IsLoggedIn()) return RedirectToLogin();
        if (!IsCoordinator()) return ForbiddenResponse();

        await PopulatePartnerUniversities(partnerUniId);
        var history = new List<PartnerHistoryRow>();

        if (partnerUniId.HasValue)
        {
            var validUniIds = await GetPartnerUniversityIds();
            if (!validUniIds.Contains(partnerUniId.Value))
            {
                ViewBag.ErrorMessage = "Selected partner university was not found. Choose a valid university from the dropdown.";
                return View(history);
            }

            var conn = _context.Database.GetDbConnection();
            await _context.Database.OpenConnectionAsync();
            try
            {
                using var cmd = conn.CreateCommand();
                cmd.CommandText = "SELECT * FROM dbo.ViewPartnerHistory(@partner_uni_id)";
                cmd.Parameters.Add(new SqlParameter("@partner_uni_id", partnerUniId.Value));

                using var r = await cmd.ExecuteReaderAsync();
                while (await r.ReadAsync())
                {
                    history.Add(new PartnerHistoryRow
                    {
                        Type = r["Type"]?.ToString() ?? "",
                        Title = r["Title"]?.ToString() ?? "",
                        StartDate = r["StartDate"] == DBNull.Value ? null : Convert.ToDateTime(r["StartDate"]),
                        EndDate = r["EndDate"] == DBNull.Value ? null : Convert.ToDateTime(r["EndDate"]),
                        Status = r["Status"]?.ToString()
                    });
                }
            }
            finally
            {
                await _context.Database.CloseConnectionAsync();
            }

            // Explicit chronological sort by date
            history = history
                .OrderByDescending(h => h.StartDate ?? DateTime.MinValue)
                .ThenByDescending(h => h.EndDate ?? DateTime.MinValue)
                .ThenBy(h => h.Title)
                .ToList();
        }

        ViewBag.SelectedPartnerUniId = partnerUniId;
        return View(history);
    }

    private async Task<List<(int Id, string Name)>> LoadPartnerUniversitiesAsync()
    {
        var list = new List<(int, string)>();
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = @"
                SELECT PU.uni_id, U.name
                FROM dbo.Partner_University PU
                INNER JOIN dbo.University U ON PU.uni_id = U.uni_id
                ORDER BY U.name";
            using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync())
            {
                list.Add((Convert.ToInt32(r["uni_id"]), r["name"]?.ToString() ?? ""));
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }
        return list;
    }

    private async Task<HashSet<int>> GetPartnerUniversityIds()
    {
        var list = await LoadPartnerUniversitiesAsync();
        return list.Select(x => x.Id).ToHashSet();
    }

    private async Task PopulatePartnerUniversities(int? selectedId = null)
    {
        var list = await LoadPartnerUniversitiesAsync();
        var items = list.Select(x => new { Id = x.Id, Name = x.Name }).ToList();
        ViewBag.PartnerUniversities = new SelectList(items, "Id", "Name", selectedId);
    }
}
