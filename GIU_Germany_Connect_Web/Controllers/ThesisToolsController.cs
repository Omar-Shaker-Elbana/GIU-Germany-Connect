using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Thesis topics: supervisors (GIU academics) see applicants and candidate co-supervisors, topic
// providers classify their topics; coordinators can check a student's eligibility.
public class ThesisToolsController : PortalController
{
    public ThesisToolsController(GIUGermanyConnectContext context, ILogger<ThesisToolsController> logger)
        : base(context, logger) { }

    // ---- supervisor ------------------------------------------------------------------------------

    // GET: /ThesisTools/Supervised
    public async Task<IActionResult> Supervised()
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.Summary = await Db.QueryAsync(Context_,
            "SELECT Topic, Co_Supervisor AS CoSupervisor, Capacity, NumberOfApplications, AcceptedStudents FROM dbo.ViewSupervisedTopics(@me) ORDER BY Topic", ("me", Me));
        ViewBag.Topics = await Db.QueryAsync(Context_,
            "SELECT TT.opp_id, O.title FROM Thesis_Topic TT JOIN Opportunity O ON O.opp_id = TT.opp_id WHERE TT.supervisor_id = @me ORDER BY O.title", ("me", Me));
        return View();
    }

    private async Task<string?> SupervisedTitle(int oppId) =>
        await Db.ScalarAsync<string>(Context_,
            "SELECT O.title FROM Thesis_Topic TT JOIN Opportunity O ON O.opp_id = TT.opp_id WHERE TT.opp_id = @o AND TT.supervisor_id = @me", ("o", oppId), ("me", Me));

    // GET: /ThesisTools/Applicants/5
    public async Task<IActionResult> Applicants(int id)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var title = await SupervisedTitle(id);
        if (title == null) return StatusCode(StatusCodes.Status403Forbidden, "Access denied: you can only see applicants of topics you supervise.");
        ViewBag.TopicTitle = title;
        ViewBag.Rows = await Db.QueryAsync(Context_,
            "SELECT Applicant, Program, gpa AS Gpa, LanguageLevel, ApplicationStatus, MatchedSkills FROM dbo.ViewTopicApplicants(@o) ORDER BY ApplicationStatus, Applicant", ("o", id));
        return View();
    }

    // GET: /ThesisTools/CoSupervisors/5
    public async Task<IActionResult> CoSupervisors(int id)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var title = await SupervisedTitle(id);
        if (title == null) return StatusCode(StatusCodes.Status403Forbidden, "Access denied: you can only look for co-supervisors of topics you supervise.");
        ViewBag.TopicTitle = title;
        ViewBag.Areas = await Db.ScalarAsync<int>(Context_, "SELECT COUNT(*) FROM Thesis_Area WHERE opp_id = @o", ("o", id));
        ViewBag.Rows = await Db.QueryAsync(Context_,
            "SELECT PartnerProfessor, SharedAreasCount FROM dbo.FindCoSupervisors(@o) ORDER BY SharedAreasCount DESC, PartnerProfessor", ("o", id));
        return View();
    }

    // ---- eligibility check ---------------------------------------------------------------------------

    // GET: /ThesisTools/Eligibility?studentId=1&oppId=2
    public async Task<IActionResult> Eligibility(int? studentId, int? oppId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        ViewBag.StudentId = studentId; ViewBag.OppId = oppId;
        ViewBag.Students = await Options("SELECT S.person_id, P.full_name + ' (' + S.student_no + ')' FROM Student S JOIN Person P ON P.person_id = S.person_id ORDER BY P.full_name");
        ViewBag.Opportunities = await Options("SELECT opp_id, title + ' (' + ISNULL([type], 'Opportunity') + ')' FROM Opportunity ORDER BY title");
        if (studentId.HasValue && oppId.HasValue)
        {
            var names = await Db.QueryAsync(Context_,
                "SELECT P.full_name AS student, O.title AS opportunity FROM Person P, Opportunity O WHERE P.person_id = @s AND O.opp_id = @o", ("s", studentId.Value), ("o", oppId.Value));
            if (names.IsEmpty) return NotFound();
            ViewBag.Names = names;
            ViewBag.Eligible = await Db.ScalarAsync<bool>(Context_, "SELECT dbo.CheckEligibility(@s, @o)", ("s", studentId.Value), ("o", oppId.Value));
            ViewBag.Missing = await Db.QueryAsync(Context_,
                "SELECT M.requirement_type AS Kind, CASE WHEN M.requirement_type = 'Course' THEN C.code + ' - ' + C.title ELSE S.name END AS Name " +
                "FROM dbo.ViewMissingRequirements(@s, @o) M LEFT JOIN Course C ON M.requirement_type = 'Course' AND C.course_id = M.requirement_id " +
                "LEFT JOIN Skill S ON M.requirement_type = 'Skill' AND S.skill_id = M.requirement_id ORDER BY M.requirement_type, Name",
                ("s", studentId.Value), ("o", oppId.Value));
            ViewBag.InProgram = await Db.ExistsAsync(Context_,
                "SELECT 1 FROM Opp_Eligible_Program E JOIN Student S ON S.program_id = E.program_id WHERE E.opp_id = @o AND S.person_id = @s", ("s", studentId.Value), ("o", oppId.Value));
        }
        return View();
    }

    // ---- topic provider --------------------------------------------------------------------------------

    // GET: /ThesisTools/MyTopics
    public async Task<IActionResult> MyTopics()
    {
        if (Gate(DevSession.RoleTopicProvider) is { } denied) return denied;
        ViewBag.Topics = await Db.QueryAsync(Context_,
            "SELECT TT.opp_id, O.title, O.[status], " +
            "(SELECT STRING_AGG(RA.name, ', ') FROM Thesis_Area TA JOIN Research_Area RA ON RA.area_id = TA.area_id WHERE TA.opp_id = TT.opp_id) AS areas " +
            "FROM Thesis_Topic TT JOIN Opportunity O ON O.opp_id = TT.opp_id WHERE TT.provider_id = @me ORDER BY O.title", ("me", Me));
        ViewBag.Unassigned = await Db.QueryAsync(Context_,
            "SELECT topic AS Topic, provider AS Provider, supervisor AS Supervisor, research_area AS ResearchArea FROM dbo.ViewTopicsWithoutCoSupervisor() ORDER BY topic");
        ViewBag.Areas = await Options("SELECT area_id, name FROM Research_Area ORDER BY name");
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddArea(int oppId, int areaId)
    {
        if (Gate(DevSession.RoleTopicProvider) is { } denied) return denied;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Thesis_Topic WHERE opp_id = @o AND provider_id = @me", ("o", oppId), ("me", Me)))
            return Back(nameof(MyTopics), null, false, "You can only classify topics you submitted.");
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Research_Area WHERE area_id = @a", ("a", areaId)))
            return Back(nameof(MyTopics), null, false, "Choose a research area.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddThesisArea", ("opp_id", oppId), ("area_id", areaId)),
            "Research area added to the topic.", duplicateMessage: "The topic is already classified under this research area.");
        return RedirectToAction(nameof(MyTopics));
    }
}
