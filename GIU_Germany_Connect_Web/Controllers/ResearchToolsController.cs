using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace GIU_Germany_Connect_Web.Controllers;

// GIU academics: research interests, partner collaborators and everything around a research project.
public class ResearchToolsController : PortalController
{
    private static readonly string[] OutputTypes = { "Publication", "Dataset", "Report", "Deliverable" };
    private static readonly string[] OutputStatuses = { "Planned", "In progress", "Submitted", "Published", "Released", "Completed" };

    public ResearchToolsController(GIUGermanyConnectContext context, ILogger<ResearchToolsController> logger)
        : base(context, logger) { }

    // ---- interests ---------------------------------------------------------------------------

    // GET: /ResearchTools/Interests
    public async Task<IActionResult> Interests()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.Mine = await Db.QueryAsync(Context_,
            "SELECT RA.area_id, RA.name, F.name AS field FROM GIU_Interest GI JOIN Research_Area RA ON RA.area_id = GI.area_id " +
            "LEFT JOIN Field F ON F.field_id = RA.field_id WHERE GI.academic_id = @me ORDER BY RA.name", ("me", Me));
        ViewBag.Options = await Options(
            "SELECT RA.area_id, RA.name + ' (' + ISNULL(F.name, 'no field') + ')' FROM Research_Area RA LEFT JOIN Field F ON F.field_id = RA.field_id " +
            "WHERE NOT EXISTS (SELECT 1 FROM GIU_Interest GI WHERE GI.academic_id = @me AND GI.area_id = RA.area_id) ORDER BY RA.name", ("me", Me));
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DeclareInterest(int areaId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Research_Area WHERE area_id = @a", ("a", areaId)))
            return Back(nameof(Interests), null, false, "Choose a research area.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.DeclareResearchInterest", ("academic_id", Me), ("area_id", areaId)),
            "Research interest declared.", duplicateMessage: "This research area is already one of your interests.");
        return RedirectToAction(nameof(Interests));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> RemoveInterest(int areaId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM GIU_Interest WHERE academic_id = @me AND area_id = @a", ("me", Me), ("a", areaId)))
            return Back(nameof(Interests), null, false, "This research area is not one of your interests.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.RemoveResearchInterest", ("academic_id", Me), ("area_id", areaId)),
            "Research interest removed.");
        return RedirectToAction(nameof(Interests));
    }

    // GET: /ResearchTools/Collaborators
    public async Task<IActionResult> Collaborators()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.Rows = await Db.QueryAsync(Context_,
            "SELECT PartnerProfessor, PartnerUniversity, SharedResearchAreas FROM dbo.FindPartnerCollaborators(@me) ORDER BY SharedResearchAreas DESC, PartnerProfessor", ("me", Me));
        ViewBag.HasInterests = await Db.ExistsAsync(Context_, "SELECT 1 FROM GIU_Interest WHERE academic_id = @me", ("me", Me));
        return View();
    }

    // GET: /ResearchTools/Deadlines?days=30
    public async Task<IActionResult> Deadlines(int? days)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var span = Math.Clamp(days ?? 30, 0, 365);
        ViewBag.Days = span;
        ViewBag.Rows = await Db.QueryAsync(Context_,
            "SELECT project AS Project, deadline AS Deadline, days_remaining AS DaysRemaining FROM dbo.GetMyProjectDeadlines(@me, @d) ORDER BY deadline", ("me", Me), ("d", span));
        return View();
    }

    // ---- one project ---------------------------------------------------------------------------

    private Task<bool> IsParticipant(int projectId) =>
        Db.ExistsAsync(Context_, "SELECT 1 FROM GIU_Participates WHERE academic_id = @me AND project_id = @p", ("me", Me), ("p", projectId));

    // GET: /ResearchTools/Project/3
    public async Task<IActionResult> Project(int id)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var project = await Db.QueryAsync(Context_,
            "SELECT project_id, title, [description], [status], start_date, end_date FROM Research_Project WHERE project_id = @p", ("p", id));
        if (project.IsEmpty) return NotFound();
        if (!await IsParticipant(id))
            return StatusCode(StatusCodes.Status403Forbidden, "Access denied: only the academics taking part in a project can manage it.");

        ViewBag.Project = project;
        ViewBag.Areas = await Db.QueryAsync(Context_, "SELECT RA.name AS ResearchArea FROM Project_Area PA JOIN Research_Area RA ON RA.area_id = PA.area_id WHERE PA.project_id = @p ORDER BY RA.name", ("p", id));
        ViewBag.Team = await Db.QueryAsync(Context_,
            "SELECT P.full_name AS Name, G.role AS Role, 'GIU' AS Institution FROM GIU_Participates G JOIN Person P ON P.person_id = G.academic_id WHERE G.project_id = @p " +
            "UNION ALL SELECT P.full_name, X.role, U.name FROM PP_Participates X JOIN Person P ON P.person_id = X.partner_prof_id " +
            "JOIN Partner_Professor PP ON PP.person_id = X.partner_prof_id LEFT JOIN Partner_Department PD ON PD.pdept_id = PP.pdept_id LEFT JOIN University U ON U.uni_id = PD.partner_uni_id WHERE X.project_id = @p", ("p", id));
        ViewBag.Deadlines = await Db.QueryAsync(Context_, "SELECT deadline AS Deadline FROM Project_Deadline WHERE project_id = @p ORDER BY deadline", ("p", id));
        ViewBag.Outputs = await Db.QueryAsync(Context_, "SELECT [type] AS [Type], title AS Title, [date] AS [Date], reference AS Reference, [status] AS [Status] FROM dbo.ViewProjectOutputs(@p) ORDER BY [date]", ("p", id));
        ViewBag.Funding = await Db.QueryAsync(Context_,
            "SELECT FO.name AS Funding, FO.agency AS Agency, FO.amount AS Amount, FO.deadline AS Deadline FROM Project_Targets_Fund T JOIN Funding_Opportunity FO ON FO.fund_id = T.fund_id WHERE T.project_id = @p ORDER BY FO.name", ("p", id));
        ViewBag.AreaOptions = await Options("SELECT RA.area_id, RA.name FROM Research_Area RA WHERE NOT EXISTS (SELECT 1 FROM Project_Area X WHERE X.project_id = @p AND X.area_id = RA.area_id) ORDER BY RA.name", ("p", id));
        ViewBag.AcademicOptions = await Options(
            "SELECT GA.person_id, P.full_name FROM GIU_Academic GA JOIN Person P ON P.person_id = GA.person_id WHERE P.account_status = 'Active' " +
            "AND NOT EXISTS (SELECT 1 FROM GIU_Participates G WHERE G.project_id = @p AND G.academic_id = GA.person_id) ORDER BY P.full_name", ("p", id));
        ViewBag.FundingOptions = await Options(
            "SELECT FO.fund_id, FO.name + ' (' + ISNULL(FO.agency, 'n/a') + ')' FROM Funding_Opportunity FO WHERE FO.[status] = 'Open' " +
            "AND NOT EXISTS (SELECT 1 FROM Project_Targets_Fund T WHERE T.project_id = @p AND T.fund_id = FO.fund_id) ORDER BY FO.name", ("p", id));
        ViewBag.OutputTypes = OutputTypes.Select(o => new SelectListItem(o, o)).ToList();
        ViewBag.OutputStatuses = OutputStatuses.Select(o => new SelectListItem(o, o)).ToList();
        return View();
    }

    private async Task<IActionResult?> CheckProject(int projectId)
    {
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Research_Project WHERE project_id = @p", ("p", projectId))) return NotFound();
        if (!await IsParticipant(projectId))
            return StatusCode(StatusCodes.Status403Forbidden, "Access denied: only the academics taking part in a project can manage it.");
        return null;
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddArea(int projectId, int areaId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckProject(projectId) is { } blocked) return blocked;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Research_Area WHERE area_id = @a", ("a", areaId)))
            return Back(nameof(Project), new { id = projectId }, false, "Choose a research area.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddProjectArea", ("project_id", projectId), ("area_id", areaId)),
            "Research area added to the project.", duplicateMessage: "The project already covers this research area.");
        return RedirectToAction(nameof(Project), new { id = projectId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddParticipant(int projectId, int academicId, string? role)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckProject(projectId) is { } blocked) return blocked;
        var route = new { id = projectId };
        role = Clean(role);
        var problem = await CheckTextAsync(("Role", role, 50, true));
        if (problem != null) return Back(nameof(Project), route, false, problem);
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM GIU_Academic WHERE person_id = @a", ("a", academicId)))
            return Back(nameof(Project), route, false, "Choose a GIU academic.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddGIUParticipant", ("academic_id", academicId), ("project_id", projectId), ("role", role)),
            "Academic added to the project.", duplicateMessage: "This academic already takes part in the project.");
        return RedirectToAction(nameof(Project), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddDeadline(int projectId, DateTime? deadline)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckProject(projectId) is { } blocked) return blocked;
        var route = new { id = projectId };
        if (deadline == null) return Back(nameof(Project), route, false, "Choose a date.");
        var window = await Db.QueryAsync(Context_, "SELECT start_date, end_date FROM Research_Project WHERE project_id = @p", ("p", projectId));
        var start = window.Get(window.Rows[0], "start_date") as DateTime?;
        var end = window.Get(window.Rows[0], "end_date") as DateTime?;
        if ((start.HasValue && deadline.Value.Date < start.Value.Date) || (end.HasValue && deadline.Value.Date > end.Value.Date))
            return Back(nameof(Project), route, false, "A deadline must fall within the project period.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddProjectDeadline", ("project_id", projectId), ("deadline", deadline.Value.Date)),
            "Deadline added.", duplicateMessage: "The project already has a deadline on this date.");
        return RedirectToAction(nameof(Project), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> RecordOutput(int projectId, string? type, string? title, DateTime? date, string? reference, string? status)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckProject(projectId) is { } blocked) return blocked;
        var route = new { id = projectId };
        title = Clean(title); reference = Clean(reference);
        var problem = await CheckTextAsync(("Title", title, 200, true), ("Reference", reference, 200, false));
        if (problem != null) return Back(nameof(Project), route, false, problem);
        if (type == null || !OutputTypes.Contains(type) || status == null || !OutputStatuses.Contains(status))
            return Back(nameof(Project), route, false, "Choose the type and the status of the output.");
        if (date == null) return Back(nameof(Project), route, false, "Choose the date of the output.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.RecordResearchOutput",
                ("project_id", projectId), ("type", type), ("title", title), ("date", date.Value.Date), ("reference", reference), ("status", status)),
            "Research output recorded.");
        return RedirectToAction(nameof(Project), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> LinkFunding(int projectId, int fundId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckProject(projectId) is { } blocked) return blocked;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Funding_Opportunity WHERE fund_id = @f AND [status] = 'Open'", ("f", fundId)))
            return Back(nameof(Project), new { id = projectId }, false, "Choose an open funding opportunity.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.LinkProjectToFunding", ("project_id", projectId), ("fund_id", fundId)),
            "Funding opportunity linked to the project.", duplicateMessage: "The project already targets this funding opportunity.");
        return RedirectToAction(nameof(Project), new { id = projectId });
    }
}
