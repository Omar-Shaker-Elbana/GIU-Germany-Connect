using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Partner professors: interests, GIU collaborators, their university's programs and co-supervision.
public class PartnerToolsController : PortalController
{
    public PartnerToolsController(GIUGermanyConnectContext context, ILogger<PartnerToolsController> logger)
        : base(context, logger) { }

    // GET: /PartnerTools/Interests
    public async Task<IActionResult> Interests()
    {
        if (Gate(DevSession.RolePartnerProfessor) is { } denied) return denied;
        ViewBag.Mine = await Db.QueryAsync(Context_,
            "SELECT RA.name AS ResearchArea, F.name AS Field FROM PP_Interest I JOIN Research_Area RA ON RA.area_id = I.area_id " +
            "LEFT JOIN Field F ON F.field_id = RA.field_id WHERE I.partner_prof_id = @me ORDER BY RA.name", ("me", Me));
        ViewBag.Options = await Options(
            "SELECT RA.area_id, RA.name + ' (' + ISNULL(F.name, 'no field') + ')' FROM Research_Area RA LEFT JOIN Field F ON F.field_id = RA.field_id " +
            "WHERE NOT EXISTS (SELECT 1 FROM PP_Interest I WHERE I.partner_prof_id = @me AND I.area_id = RA.area_id) ORDER BY RA.name", ("me", Me));
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> DeclareInterest(int areaId)
    {
        if (Gate(DevSession.RolePartnerProfessor) is { } denied) return denied;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Research_Area WHERE area_id = @a", ("a", areaId)))
            return Back(nameof(Interests), null, false, "Choose a research area.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.DeclarePartnerInterest", ("partner_prof_id", Me), ("area_id", areaId)),
            "Research interest declared.", duplicateMessage: "This research area is already one of your interests.");
        return RedirectToAction(nameof(Interests));
    }

    // GET: /PartnerTools/Collaborators
    public async Task<IActionResult> Collaborators()
    {
        if (Gate(DevSession.RolePartnerProfessor) is { } denied) return denied;
        ViewBag.Rows = await Db.QueryAsync(Context_,
            "SELECT GIUAcademic, Department, SharedResearchAreas FROM dbo.FindGIUCollaborators(@me) ORDER BY SharedResearchAreas DESC, GIUAcademic", ("me", Me));
        ViewBag.HasInterests = await Db.ExistsAsync(Context_, "SELECT 1 FROM PP_Interest WHERE partner_prof_id = @me", ("me", Me));
        return View();
    }

    // GET: /PartnerTools/Programs
    public async Task<IActionResult> Programs()
    {
        if (Gate(DevSession.RolePartnerProfessor) is { } denied) return denied;
        ViewBag.Rows = await Db.QueryAsync(Context_,
            "SELECT department AS Department, program AS Program, degree_level AS DegreeLevel, fields AS Field FROM dbo.ViewMyUniversityPrograms(@me) ORDER BY department, program", ("me", Me));
        return View();
    }

    // GET: /PartnerTools/CoSupervision
    public async Task<IActionResult> CoSupervision()
    {
        if (Gate(DevSession.RolePartnerProfessor) is { } denied) return denied;
        ViewBag.Mine = await Db.QueryAsync(Context_, "SELECT topic AS Topic, GIU_supervisor AS GIUSupervisor, accepted_student AS AcceptedStudent FROM dbo.ViewCoSupervisedTopics(@me) ORDER BY topic", ("me", Me));
        ViewBag.Open = await Db.QueryAsync(Context_,
            "SELECT TT.opp_id, O.title, Sup.full_name AS supervisor, " +
            "(SELECT STRING_AGG(RA.name, ', ') FROM Thesis_Area TA JOIN Research_Area RA ON RA.area_id = TA.area_id WHERE TA.opp_id = TT.opp_id) AS areas, " +
            "(SELECT COUNT(*) FROM Thesis_Area TA JOIN PP_Interest I ON I.area_id = TA.area_id WHERE TA.opp_id = TT.opp_id AND I.partner_prof_id = @me) AS shared " +
            "FROM Thesis_Topic TT JOIN Opportunity O ON O.opp_id = TT.opp_id LEFT JOIN Person Sup ON Sup.person_id = TT.supervisor_id " +
            "WHERE TT.co_supervisor_id IS NULL AND O.[status] = 'Open' ORDER BY shared DESC, O.title", ("me", Me));
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Accept(int oppId)
    {
        if (Gate(DevSession.RolePartnerProfessor) is { } denied) return denied;
        // The procedure overwrites any existing co-supervisor, so only topics without one are accepted here.
        if (!await Db.ExistsAsync(Context_,
                "SELECT 1 FROM Thesis_Topic TT JOIN Opportunity O ON O.opp_id = TT.opp_id WHERE TT.opp_id = @o AND TT.co_supervisor_id IS NULL AND O.[status] = 'Open'", ("o", oppId)))
            return Back(nameof(CoSupervision), null, false, "This topic is no longer open for a co-supervisor.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AcceptCoSupervision", ("opp_id", oppId), ("co_supervisor_id", Me)),
            "You are now the co-supervisor of this thesis topic.");
        return RedirectToAction(nameof(CoSupervision));
    }
}
