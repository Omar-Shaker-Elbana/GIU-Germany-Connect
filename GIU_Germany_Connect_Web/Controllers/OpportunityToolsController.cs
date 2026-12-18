using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Program Coordinator: seats left, requirements of an opportunity and deadline reminders.
public class OpportunityToolsController : PortalController
{
    public OpportunityToolsController(GIUGermanyConnectContext context, ILogger<OpportunityToolsController> logger)
        : base(context, logger) { }

    // GET: /OpportunityTools
    public async Task<IActionResult> Index()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.Opportunities = await Db.QueryAsync(Context_,
            "SELECT O.opp_id, O.title, O.[type], O.[status], O.app_close_date, O.capacity, dbo.GetRemainingCapacity(O.opp_id) AS remaining " +
            "FROM Opportunity O ORDER BY CASE WHEN O.[status] = 'Open' THEN 0 ELSE 1 END, O.app_close_date DESC, O.title");
        return View();
    }

    // GET: /OpportunityTools/Requirements/5
    public async Task<IActionResult> Requirements(int id)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var opp = await Db.QueryAsync(Context_,
            "SELECT opp_id, title, [type], [status], capacity, app_open_date, app_close_date FROM Opportunity WHERE opp_id = @id", ("id", id));
        if (opp.IsEmpty) return NotFound();
        ViewBag.Opp = opp;
        ViewBag.Remaining = await Db.ScalarAsync<int>(Context_, "SELECT dbo.GetRemainingCapacity(@id)", ("id", id));
        ViewBag.Fields = await Db.QueryAsync(Context_, "SELECT F.name AS Field FROM Opp_Field X JOIN Field F ON F.field_id = X.field_id WHERE X.opp_id = @id ORDER BY F.name", ("id", id));
        ViewBag.Programs = await Db.QueryAsync(Context_, "SELECT P.name AS Program FROM Opp_Eligible_Program X JOIN Program P ON P.program_id = X.program_id WHERE X.opp_id = @id ORDER BY P.name", ("id", id));
        ViewBag.Courses = await Db.QueryAsync(Context_, "SELECT C.code AS Code, C.title AS Course FROM Opp_Prereq_Course X JOIN Course C ON C.course_id = X.course_id WHERE X.opp_id = @id ORDER BY C.code", ("id", id));
        ViewBag.Skills = await Db.QueryAsync(Context_, "SELECT S.name AS Skill FROM Opp_Skill X JOIN Skill S ON S.skill_id = X.skill_id WHERE X.opp_id = @id ORDER BY S.name", ("id", id));
        ViewBag.Languages = await Db.QueryAsync(Context_, "SELECT language_req AS Language FROM Opp_Language_Req WHERE opp_id = @id ORDER BY language_req", ("id", id));
        ViewBag.Dates = await Db.QueryAsync(Context_, "SELECT relevant_date AS [Date] FROM Opp_Relevant_Date WHERE opp_id = @id ORDER BY relevant_date", ("id", id));
        ViewBag.FieldOptions = await Options("SELECT F.field_id, F.name FROM Field F WHERE NOT EXISTS (SELECT 1 FROM Opp_Field X WHERE X.opp_id = @id AND X.field_id = F.field_id) ORDER BY F.name", ("id", id));
        ViewBag.CourseOptions = await Options("SELECT C.course_id, C.code + ' - ' + C.title FROM Course C WHERE NOT EXISTS (SELECT 1 FROM Opp_Prereq_Course X WHERE X.opp_id = @id AND X.course_id = C.course_id) ORDER BY C.code", ("id", id));
        ViewBag.SkillOptions = await Options("SELECT S.skill_id, S.name FROM Skill S WHERE NOT EXISTS (SELECT 1 FROM Opp_Skill X WHERE X.opp_id = @id AND X.skill_id = S.skill_id) ORDER BY S.name", ("id", id));
        return View();
    }

    private async Task<IActionResult?> CheckOpportunity(int id) =>
        await Db.ExistsAsync(Context_, "SELECT 1 FROM Opportunity WHERE opp_id = @id", ("id", id)) ? null : NotFound();

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddField(int oppId, int fieldId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckOpportunity(oppId) is { } missing) return missing;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Field WHERE field_id = @f", ("f", fieldId)))
            return Back(nameof(Requirements), new { id = oppId }, false, "Choose an academic field.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.AddOpportunityField", ("opp_id", oppId), ("field_id", fieldId)),
            "Academic field added to the opportunity.", duplicateMessage: "The opportunity already has this field.");
        return RedirectToAction(nameof(Requirements), new { id = oppId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddPrerequisite(int oppId, int courseId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckOpportunity(oppId) is { } missing) return missing;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Course WHERE course_id = @c", ("c", courseId)))
            return Back(nameof(Requirements), new { id = oppId }, false, "Choose a course.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.AddOpportunityPrerequisite", ("opp_id", oppId), ("course_id", courseId)),
            "Prerequisite course added.", duplicateMessage: "The opportunity already requires this course.");
        return RedirectToAction(nameof(Requirements), new { id = oppId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddSkill(int oppId, int skillId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckOpportunity(oppId) is { } missing) return missing;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Skill WHERE skill_id = @s", ("s", skillId)))
            return Back(nameof(Requirements), new { id = oppId }, false, "Choose a skill.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.AddRequiredSkill", ("opp_id", oppId), ("skill_id", skillId)),
            "Required skill added.", duplicateMessage: "The opportunity already requires this skill.");
        return RedirectToAction(nameof(Requirements), new { id = oppId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddLanguage(int oppId, string? language)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckOpportunity(oppId) is { } missing) return missing;
        language = Clean(language);
        var problem = await CheckTextAsync(("Language requirement", language, 50, true));
        if (problem != null) return Back(nameof(Requirements), new { id = oppId }, false, problem);
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.AddLanguageRequirement", ("opp_id", oppId), ("language_req", language)),
            "Language requirement added.", duplicateMessage: "The opportunity already has this language requirement.");
        return RedirectToAction(nameof(Requirements), new { id = oppId });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddDate(int oppId, DateTime? date)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (await CheckOpportunity(oppId) is { } missing) return missing;
        if (date == null) return Back(nameof(Requirements), new { id = oppId }, false, "Choose a date.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.AddRelevantDate", ("opp_id", oppId), ("relevant_date", date.Value.Date)),
            "Relevant date added.", duplicateMessage: "This date is already recorded for the opportunity.");
        return RedirectToAction(nameof(Requirements), new { id = oppId });
    }

    // GET: /OpportunityTools/Reminders
    public IActionResult Reminders()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        return View();
    }

    // POST: /OpportunityTools/Reminders
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Reminders(int daysAhead)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        if (daysAhead < 0 || daysAhead > 90)
            return Back(nameof(Reminders), null, false, "Enter a number of days between 0 and 90.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.NotifyUpcomingDeadlines", ("days_ahead", daysAhead)),
            $"Reminders were sent to eligible students who have not applied to opportunities closing in {daysAhead} day{(daysAhead == 1 ? "" : "s")}.");
        return RedirectToAction(nameof(Reminders));
    }
}
