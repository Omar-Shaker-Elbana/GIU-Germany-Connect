using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Cooperation Coordinator: research agreements, general MoUs and what each agreement covers.
public class CooperationController : PortalController
{
    public CooperationController(GIUGermanyConnectContext context, ILogger<CooperationController> logger)
        : base(context, logger) { }

    private Task<List<Microsoft.AspNetCore.Mvc.Rendering.SelectListItem>> PartnerOptions() =>
        Options("SELECT PU.uni_id, U.name FROM Partner_University PU JOIN University U ON U.uni_id = PU.uni_id ORDER BY U.name");

    // ---- new research agreement ------------------------------------------------------------

    public async Task<IActionResult> NewResearch()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.Partners = await PartnerOptions();
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> NewResearch(string? title, string? scope, DateTime? startDate, DateTime? endDate,
        int partnerUniId, string? ipTerms, string? fundingFramework)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        title = Clean(title); scope = Clean(scope); ipTerms = Clean(ipTerms); fundingFramework = Clean(fundingFramework);
        var problem = await CheckTextAsync(("Title", title, 200, true), ("Scope", scope, 500, false),
            ("Intellectual property terms", ipTerms, 500, false), ("Funding framework", fundingFramework, 300, false))
            ?? ValidateDates(startDate, endDate);
        if (problem != null) return Back(nameof(NewResearch), null, false, problem);
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Partner_University WHERE uni_id = @u", ("u", partnerUniId)))
            return Back(nameof(NewResearch), null, false, "Choose the partner university.");

        var ok = await SaveAsync(() => Db.ProcAsync(Context_, "dbo.CreateResearchAgreement",
                ("title", title), ("scope", scope), ("start_date", startDate!.Value.Date), ("end_date", endDate!.Value.Date),
                ("partner_uni_id", partnerUniId), ("coordinator_id", Me), ("ip_terms", ipTerms), ("funding_framework", fundingFramework)),
            "Research agreement created.");
        return ok ? RedirectToAction("Index", "Agreements") : RedirectToAction(nameof(NewResearch));
    }

    // ---- new general MoU -------------------------------------------------------------------

    public async Task<IActionResult> NewMoU()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.Partners = await PartnerOptions();
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> NewMoU(string? title, string? scope, DateTime? startDate, DateTime? endDate,
        int partnerUniId, string? intent, string? collabScope, string? renewalTerms)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        title = Clean(title); scope = Clean(scope); intent = Clean(intent); collabScope = Clean(collabScope); renewalTerms = Clean(renewalTerms);
        var problem = await CheckTextAsync(("Title", title, 200, true), ("Scope", scope, 500, false),
            ("Intent", intent, 500, false), ("Collaboration scope", collabScope, 500, false), ("Renewal terms", renewalTerms, 300, false))
            ?? ValidateDates(startDate, endDate);
        if (problem != null) return Back(nameof(NewMoU), null, false, problem);
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Partner_University WHERE uni_id = @u", ("u", partnerUniId)))
            return Back(nameof(NewMoU), null, false, "Choose the partner university.");

        var ok = await SaveAsync(() => Db.ProcAsync(Context_, "dbo.CreateGeneralMoU",
                ("title", title), ("scope", scope), ("start_date", startDate!.Value.Date), ("end_date", endDate!.Value.Date),
                ("partner_uni_id", partnerUniId), ("coordinator_id", Me), ("intent", intent), ("collab_scope", collabScope), ("renewal_terms", renewalTerms)),
            "General memorandum of understanding created.");
        return ok ? RedirectToAction("Index", "Agreements") : RedirectToAction(nameof(NewMoU));
    }

    private static string? ValidateDates(DateTime? start, DateTime? end)
    {
        if (start == null || end == null) return "Choose both a start date and an end date.";
        if (end.Value.Date < start.Value.Date) return "The end date cannot be before the start date.";
        return null;
    }

    // ---- what an agreement covers ----------------------------------------------------------

    // GET: /Cooperation/Manage/5
    public async Task<IActionResult> Manage(int id)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var agreement = await LoadAgreementAsync(id);
        if (agreement == null) return NotFound();

        var row = agreement.Rows[0];
        var type = agreement.Text(row, "agr_type");
        ViewBag.Agreement = agreement;
        ViewBag.CanManage = CanManage(agreement);
        ViewBag.Type = type;

        if (type == "Mobility")
        {
            ViewBag.Programs = await Db.QueryAsync(Context_,
                "SELECT P.name AS Program, P.degree_level AS Level FROM Mob_Agr_Program MP JOIN Program P ON P.program_id = MP.program_id WHERE MP.agreement_id = @id ORDER BY P.name", ("id", id));
            ViewBag.Semesters = await Db.QueryAsync(Context_,
                "SELECT semester AS Semester FROM Mob_Agr_Semester WHERE agreement_id = @id ORDER BY semester", ("id", id));
            ViewBag.ProgramOptions = await Options(
                "SELECT P.program_id, P.name + ' (' + ISNULL(P.degree_level, 'n/a') + ')' FROM Program P " +
                "WHERE NOT EXISTS (SELECT 1 FROM Mob_Agr_Program MP WHERE MP.agreement_id = @id AND MP.program_id = P.program_id) ORDER BY P.name", ("id", id));
            ViewBag.UsagePercent = await Db.ScalarAsync<decimal>(Context_, "SELECT dbo.GetAgreementSeatUsage(@id)", ("id", id));
            ViewBag.UsedSeats = await Db.ScalarAsync<int>(Context_,
                "SELECT COUNT(A.app_id) FROM Opportunity O JOIN Application A ON A.opp_id = O.opp_id WHERE O.agreement_id = @id AND A.status = 'Accepted'", ("id", id));
        }
        else if (type == "Research")
        {
            ViewBag.Areas = await Db.QueryAsync(Context_,
                "SELECT RA.name AS ResearchArea, F.name AS Field FROM Res_Agr_Area RAA JOIN Research_Area RA ON RA.area_id = RAA.area_id LEFT JOIN Field F ON F.field_id = RA.field_id WHERE RAA.agreement_id = @id ORDER BY RA.name", ("id", id));
            ViewBag.AreaOptions = await Options(
                "SELECT RA.area_id, RA.name FROM Research_Area RA " +
                "WHERE NOT EXISTS (SELECT 1 FROM Res_Agr_Area X WHERE X.agreement_id = @id AND X.area_id = RA.area_id) ORDER BY RA.name", ("id", id));
        }
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddProgram(int agreementId, int programId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var check = await CheckManageAsync(agreementId, "Mobility");
        if (check != null) return check;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Program WHERE program_id = @p", ("p", programId)))
            return Back(nameof(Manage), new { id = agreementId }, false, "Choose a program.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddAgreementProgram", ("agreement_id", agreementId), ("program_id", programId)),
            "Program added to the agreement.", duplicateMessage: "This program is already covered by the agreement.");
        return RedirectToAction(nameof(Manage), new { id = agreementId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddSemester(int agreementId, string? semester)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var check = await CheckManageAsync(agreementId, "Mobility");
        if (check != null) return check;
        semester = Clean(semester);
        var problem = await CheckTextAsync(("Semester", semester, 30, true));
        if (problem != null) return Back(nameof(Manage), new { id = agreementId }, false, problem);
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddAgreementSemester", ("agreement_id", agreementId), ("semester", semester)),
            "Semester added to the agreement.", duplicateMessage: "This semester is already covered by the agreement.");
        return RedirectToAction(nameof(Manage), new { id = agreementId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddArea(int agreementId, int areaId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var check = await CheckManageAsync(agreementId, "Research");
        if (check != null) return check;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Research_Area WHERE area_id = @a", ("a", areaId)))
            return Back(nameof(Manage), new { id = agreementId }, false, "Choose a research area.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddAgreementResearchArea", ("agreement_id", agreementId), ("area_id", areaId)),
            "Research area added to the agreement.", duplicateMessage: "This research area is already covered by the agreement.");
        return RedirectToAction(nameof(Manage), new { id = agreementId });
    }

    private Task<ResultSet?> LoadAgreementAsync(int id) => LoadAsync(id);

    private async Task<ResultSet?> LoadAsync(int id)
    {
        var result = await Db.QueryAsync(Context_,
            "SELECT CA.agreement_id, CA.title, CA.scope, CA.start_date, CA.end_date, CA.status, CA.coordinator_id, " +
            "U.name AS partner, OWN.account_status AS owner_status, MA.seat_quota, " +
            "CASE WHEN MA.agreement_id IS NOT NULL THEN 'Mobility' WHEN RA.agreement_id IS NOT NULL THEN 'Research' " +
            "WHEN GM.agreement_id IS NOT NULL THEN 'General MoU' ELSE 'Other' END AS agr_type " +
            "FROM Cooperation_Agreement CA JOIN University U ON U.uni_id = CA.partner_uni_id " +
            "LEFT JOIN Person OWN ON OWN.person_id = CA.coordinator_id " +
            "LEFT JOIN Mobility_Agreement MA ON MA.agreement_id = CA.agreement_id " +
            "LEFT JOIN Research_Agreement RA ON RA.agreement_id = CA.agreement_id " +
            "LEFT JOIN General_MoU GM ON GM.agreement_id = CA.agreement_id WHERE CA.agreement_id = @id", ("id", id));
        return result.IsEmpty ? null : result;
    }

    // Same rule as the agreement list: the agreement's coordinator manages it; if that account is
    // no longer active (or there is none), any coordinator may step in.
    private bool CanManage(ResultSet agreement)
    {
        var row = agreement.Rows[0];
        var coordinator = agreement.Get(row, "coordinator_id");
        if (coordinator == null || Convert.ToInt32(coordinator) == Me) return true;
        return agreement.Text(row, "owner_status") != "Active";
    }

    private async Task<IActionResult?> CheckManageAsync(int agreementId, string requiredType)
    {
        var agreement = await LoadAsync(agreementId);
        if (agreement == null) return NotFound();
        if (!CanManage(agreement))
            return StatusCode(StatusCodes.Status403Forbidden, "Access denied: only the coordinator of this agreement can change it.");
        if (agreement.Text(agreement.Rows[0], "agr_type") != requiredType)
            return Back(nameof(Manage), new { id = agreementId }, false, $"This action only applies to {requiredType.ToLowerInvariant()} agreements.");
        return null;
    }
}
