using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Interviews: coordinators assign interviewers; interviewers record the outcome of their interviews.
public class InterviewDeskController : PortalController
{
    private static readonly string[] Outcomes = { "Passed", "Failed", "Needs follow-up" };
    private static readonly string[] InterviewerRoles =
        { DevSession.RoleCoordinator, DevSession.RoleInterviewer, DevSession.RoleTopicProvider, DevSession.RolePartnerProfessor, DevSession.RoleCompanyRep };

    public InterviewDeskController(GIUGermanyConnectContext context, ILogger<InterviewDeskController> logger)
        : base(context, logger) { }

    // ---- coordinator: assign interviewers ----------------------------------------------------

    // GET: /InterviewDesk?oppId=3
    public async Task<IActionResult> Index(int? oppId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.OppId = oppId;
        ViewBag.Opportunities = await Options(
            "SELECT DISTINCT O.opp_id, O.title FROM Opportunity O JOIN Application A ON A.opp_id = O.opp_id JOIN Interview I ON I.app_id = A.app_id ORDER BY O.title");
        if (oppId.HasValue)
        {
            ViewBag.Interviews = await Db.QueryAsync(Context_,
                "SELECT I.interview_id, P.full_name AS student, I.[date], I.[time], I.location_mode, I.outcome, " +
                "(SELECT STRING_AGG(IP.full_name, ', ') FROM Conducts_Interview CI JOIN Interviewer IV ON IV.interviewer_id = CI.interviewer_id " +
                " JOIN Person IP ON IP.person_id = IV.person_id WHERE CI.interview_id = I.interview_id) AS interviewers " +
                "FROM Interview I JOIN Application A ON A.app_id = I.app_id JOIN Person P ON P.person_id = A.student_id " +
                "WHERE A.opp_id = @opp ORDER BY I.[date], I.[time]", ("opp", oppId.Value));
            ViewBag.Interviewers = await Options(
                "SELECT IV.interviewer_id, P.full_name + ' - ' + ISNULL(IV.role, 'Interviewer') FROM Interviewer IV JOIN Person P ON P.person_id = IV.person_id " +
                "WHERE P.account_status = 'Active' ORDER BY P.full_name");
        }
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Assign(int oppId, int interviewId, int interviewerId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var route = new { oppId };
        if (!await Db.ExistsAsync(Context_,
                "SELECT 1 FROM Interview I JOIN Application A ON A.app_id = I.app_id WHERE I.interview_id = @i AND A.opp_id = @o", ("i", interviewId), ("o", oppId)))
            return Back(nameof(Index), route, false, "That interview does not belong to the selected opportunity.");
        if (!await Db.ExistsAsync(Context_,
                "SELECT 1 FROM Interviewer IV JOIN Person P ON P.person_id = IV.person_id WHERE IV.interviewer_id = @v AND P.account_status = 'Active'", ("v", interviewerId)))
            return Back(nameof(Index), route, false, "Choose an active interviewer.");
        await SaveAsync(() => Db.ProcQueryAsync(Context_, "dbo.AssignInterviewer", ("interview_id", interviewId), ("interviewer_id", interviewerId)),
            "Interviewer assigned.", duplicateMessage: "This interviewer is already assigned to the interview.");
        return RedirectToAction(nameof(Index), route);
    }

    // ---- interviewer: my interviews ------------------------------------------------------------

    private Task<int?> MyInterviewerIdAsync() =>
        Db.ScalarAsync<int?>(Context_, "SELECT interviewer_id FROM Interviewer WHERE person_id = @p", ("p", Me));

    // GET: /InterviewDesk/Mine
    public async Task<IActionResult> Mine()
    {
        if (Gate(InterviewerRoles) is { } denied) return denied;
        var interviewerId = await MyInterviewerIdAsync();
        ViewBag.IsInterviewer = interviewerId.HasValue;
        ViewBag.Outcomes = Outcomes;
        ViewBag.Interviews = interviewerId.HasValue
            ? await Db.QueryAsync(Context_,
                "SELECT I.interview_id, P.full_name AS student, O.title AS opportunity, I.[date], I.[time], I.location_mode, I.outcome, I.notes " +
                "FROM Conducts_Interview CI JOIN Interview I ON I.interview_id = CI.interview_id JOIN Application A ON A.app_id = I.app_id " +
                "JOIN Opportunity O ON O.opp_id = A.opp_id JOIN Person P ON P.person_id = A.student_id " +
                "WHERE CI.interviewer_id = @v ORDER BY I.[date] DESC, I.[time] DESC", ("v", interviewerId.Value))
            : new ResultSet();
        ViewBag.Today = await TodayAsync();
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Evaluate(int interviewId, string? outcome, string? notes)
    {
        if (Gate(InterviewerRoles) is { } denied) return denied;
        var interviewerId = await MyInterviewerIdAsync();
        if (!interviewerId.HasValue ||
            !await Db.ExistsAsync(Context_, "SELECT 1 FROM Conducts_Interview WHERE interview_id = @i AND interviewer_id = @v", ("i", interviewId), ("v", interviewerId.Value)))
            return StatusCode(StatusCodes.Status403Forbidden, "Access denied: you can only evaluate interviews you conduct.");
        if (outcome == null || !Outcomes.Contains(outcome))
            return Back(nameof(Mine), null, false, "Choose Passed, Failed or Needs follow-up.");
        notes = Clean(notes);
        var problem = await CheckTextAsync(("Notes", notes, 500, false));
        if (problem != null) return Back(nameof(Mine), null, false, problem);
        var interviewDay = await Db.ScalarAsync<DateTime?>(Context_, "SELECT [date] FROM Interview WHERE interview_id = @i", ("i", interviewId));
        if (interviewDay.HasValue && interviewDay.Value.Date > await TodayAsync())
            return Back(nameof(Mine), null, false, "This interview has not taken place yet.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.EvaluateInterview", ("interview_id", interviewId), ("outcome", outcome), ("notes", notes)),
            "Interview outcome saved.");
        return RedirectToAction(nameof(Mine));
    }
}
