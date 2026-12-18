using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace GIU_Germany_Connect_Web.Controllers;

// Program Coordinator: follow a student's participation - travel status, course equivalencies,
// transferred credits and funding.
public class ParticipationDeskController : PortalController
{
    private static readonly string[] PreTravel = { "Not started", "Documents pending", "Visa approved", "Flights booked", "Completed" };
    private static readonly string[] During = { "Not started", "Currently studying", "Completed" };
    private static readonly string[] Post = { "Not started", "In progress", "Completed" };
    private static readonly string[] Payment = { "Pending", "Paid", "Waived" };
    private static readonly string[] Visa = { "Not required", "Pending", "Approved", "Rejected" };
    private static readonly string[] Travel = { "Not booked", "Booked", "Completed" };

    public ParticipationDeskController(GIUGermanyConnectContext context, ILogger<ParticipationDeskController> logger)
        : base(context, logger) { }

    private static List<SelectListItem> Items(IEnumerable<string> values) => values.Select(v => new SelectListItem(v, v)).ToList();

    // GET: /ParticipationDesk
    public async Task<IActionResult> Index()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.Participations = await Db.QueryAsync(Context_,
            "SELECT Pa.part_id, P.full_name AS student, O.title AS opportunity, O.[type], Pa.[status], Pa.start_date, Pa.end_date, " +
            "CASE WHEN M.part_id IS NOT NULL THEN 'Mobility' WHEN PP.part_id IS NOT NULL THEN 'Program participation' ELSE 'Other' END AS kind " +
            "FROM Participation Pa JOIN Application A ON A.app_id = Pa.app_id JOIN Person P ON P.person_id = A.student_id " +
            "JOIN Opportunity O ON O.opp_id = A.opp_id LEFT JOIN Mobility M ON M.part_id = Pa.part_id " +
            "LEFT JOIN Program_Participation PP ON PP.part_id = Pa.part_id ORDER BY Pa.part_id DESC");
        return View();
    }

    // GET: /ParticipationDesk/Manage/4
    public async Task<IActionResult> Manage(int id)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var part = await Db.QueryAsync(Context_,
            "SELECT Pa.part_id, Pa.[status], Pa.start_date, Pa.end_date, P.full_name AS student, O.title AS opportunity, " +
            "CASE WHEN M.part_id IS NOT NULL THEN 'Mobility' WHEN PP.part_id IS NOT NULL THEN 'Program' ELSE 'Other' END AS kind, " +
            "M.pre_travel_status, M.during_status, M.post_status, M.final_outcome, PP.payment_status, PP.visa_status, PP.travel_status " +
            "FROM Participation Pa JOIN Application A ON A.app_id = Pa.app_id JOIN Person P ON P.person_id = A.student_id " +
            "JOIN Opportunity O ON O.opp_id = A.opp_id LEFT JOIN Mobility M ON M.part_id = Pa.part_id " +
            "LEFT JOIN Program_Participation PP ON PP.part_id = Pa.part_id WHERE Pa.part_id = @id", ("id", id));
        if (part.IsEmpty) return NotFound();
        ViewBag.Part = part;
        ViewBag.PreTravel = Items(PreTravel); ViewBag.During = Items(During); ViewBag.Post = Items(Post);
        ViewBag.Payment = Items(Payment); ViewBag.Visa = Items(Visa); ViewBag.Travel = Items(Travel);
        if (part.Text(part.Rows[0], "kind") == "Mobility")
        {
            ViewBag.Equivalencies = await Db.QueryAsync(Context_,
                "SELECT CE.host_course_title, CE.host_credits, CE.transferred_credits, CE.approval_status, C.code, C.title AS giu_title " +
                "FROM Course_Equivalency CE LEFT JOIN Course C ON C.course_id = CE.giu_course_id WHERE CE.part_id = @id ORDER BY CE.host_course_title", ("id", id));
            ViewBag.Credits = await Db.ScalarAsync<decimal>(Context_, "SELECT dbo.GetTransferredCredits(@id)", ("id", id));
            ViewBag.Courses = await Options("SELECT course_id, code + ' - ' + title FROM Course ORDER BY code");
            ViewBag.Funding = await Db.QueryAsync(Context_,
                "SELECT FO.name AS Funding, FO.agency AS Agency, FO.[type] AS [Type], FO.amount AS Amount FROM Fund_Supports_Mobility FS " +
                "JOIN Funding_Opportunity FO ON FO.fund_id = FS.fund_id WHERE FS.part_id = @id ORDER BY FO.name", ("id", id));
            ViewBag.FundingOptions = await Options(
                "SELECT FO.fund_id, FO.name + ' (' + ISNULL(FO.agency, 'n/a') + ')' FROM Funding_Opportunity FO WHERE FO.[status] = 'Open' " +
                "AND NOT EXISTS (SELECT 1 FROM Fund_Supports_Mobility FS WHERE FS.part_id = @id AND FS.fund_id = FO.fund_id) ORDER BY FO.name", ("id", id));
        }
        return View();
    }

    private Task<bool> IsKind(int partId, string table) =>
        Db.ExistsAsync(Context_, "SELECT 1 FROM " + table + " WHERE part_id = @p", ("p", partId));

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateMobility(int partId, string? preTravel, string? during, string? post, string? finalOutcome)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var route = new { id = partId };
        if (!await IsKind(partId, "Mobility")) return Back(nameof(Manage), route, false, "This participation is not a mobility.");
        if (preTravel == null || !PreTravel.Contains(preTravel) || during == null || !During.Contains(during) || post == null || !Post.Contains(post))
            return Back(nameof(Manage), route, false, "Choose a status for each stage of the mobility.");
        finalOutcome = Clean(finalOutcome);
        var problem = await CheckTextAsync(("Final outcome", finalOutcome, 300, false));
        if (problem != null) return Back(nameof(Manage), route, false, problem);
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.UpdateMobilityStatus",
                ("part_id", partId), ("pre_travel_status", preTravel), ("during_status", during), ("post_status", post), ("final_outcome", finalOutcome)),
            "Mobility status updated.");
        return RedirectToAction(nameof(Manage), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateProgram(int partId, string? payment, string? visa, string? travel)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var route = new { id = partId };
        if (!await IsKind(partId, "Program_Participation")) return Back(nameof(Manage), route, false, "This participation is not a short program.");
        if (payment == null || !Payment.Contains(payment) || visa == null || !Visa.Contains(visa) || travel == null || !Travel.Contains(travel))
            return Back(nameof(Manage), route, false, "Choose a payment, visa and travel status.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.UpdateProgramParticipation",
                ("part_id", partId), ("payment_status", payment), ("visa_status", visa), ("travel_status", travel)),
            "Program participation updated.");
        return RedirectToAction(nameof(Manage), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> RecordEquivalency(int partId, string? hostCourseTitle, decimal? hostCredits, decimal? transferredCredits, int giuCourseId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var route = new { id = partId };
        if (!await IsKind(partId, "Mobility")) return Back(nameof(Manage), route, false, "Course equivalencies belong to mobilities.");
        hostCourseTitle = Clean(hostCourseTitle);
        var problem = await CheckTextAsync(("Host course title", hostCourseTitle, 150, true));
        if (problem != null) return Back(nameof(Manage), route, false, problem);
        if (hostCredits is null or <= 0 or > 99 || transferredCredits is null or < 0 or > 99)
            return Back(nameof(Manage), route, false, "Enter credits between 0 and 99 (host credits above 0).");
        if (transferredCredits > hostCredits)
            return Back(nameof(Manage), route, false, "Transferred credits cannot be more than the host credits.");
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Course WHERE course_id = @c", ("c", giuCourseId)))
            return Back(nameof(Manage), route, false, "Choose the GIU course it maps to.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.RecordCourseEquivalency",
                ("part_id", partId), ("host_course_title", hostCourseTitle), ("host_credits", Math.Round(hostCredits.Value, 1)),
                ("transferred_credits", Math.Round(transferredCredits.Value, 1)), ("giu_course_id", giuCourseId)),
            "Course equivalency recorded and waiting for approval.",
            duplicateMessage: "A course with this title is already recorded for this mobility.");
        return RedirectToAction(nameof(Manage), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DecideEquivalency(int partId, string? hostCourseTitle, string? decision)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var route = new { id = partId };
        if (decision is not ("Approved" or "Rejected")) return Back(nameof(Manage), route, false, "Choose Approved or Rejected.");
        if (!await Db.ExistsAsync(Context_,
                "SELECT 1 FROM Course_Equivalency WHERE part_id = @p AND host_course_title = @t AND approval_status = 'Pending'", ("p", partId), ("t", hostCourseTitle)))
            return Back(nameof(Manage), route, false, "Only equivalencies that are still pending can be decided.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.DecideCourseEquivalency",
                ("part_id", partId), ("host_course_title", hostCourseTitle), ("approval_status", decision)),
            $"Course equivalency {decision.ToLowerInvariant()}.");
        return RedirectToAction(nameof(Manage), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> LinkFunding(int partId, int fundId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var route = new { id = partId };
        if (!await IsKind(partId, "Mobility")) return Back(nameof(Manage), route, false, "Funding can only support mobilities.");
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Funding_Opportunity WHERE fund_id = @f AND [status] = 'Open'", ("f", fundId)))
            return Back(nameof(Manage), route, false, "Choose an open funding opportunity.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.LinkFundingToMobility", ("fund_id", fundId), ("part_id", partId)),
            "Funding linked to the mobility.", duplicateMessage: "This funding is already linked to the mobility.");
        return RedirectToAction(nameof(Manage), route);
    }
}
