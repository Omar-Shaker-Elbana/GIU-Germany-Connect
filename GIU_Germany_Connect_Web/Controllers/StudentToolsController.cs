using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;

namespace GIU_Germany_Connect_Web.Controllers;

// Student: fields and interests, readiness for an opportunity, thesis topics, course
// equivalencies, funding and application documents.
public class StudentToolsController : PortalController
{
    private static readonly string[] DocumentTypes =
        { "CV", "Transcript", "Motivation Letter", "Recommendation Letter", "Language Certificate", "Passport Copy", "Other" };

    public StudentToolsController(GIUGermanyConnectContext context, ILogger<StudentToolsController> logger)
        : base(context, logger) { }

    // GET: /StudentTools/Interests
    public async Task<IActionResult> Interests()
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        ViewBag.Fields = await Db.QueryAsync(Context_, "SELECT name AS Field, description AS Description FROM dbo.ViewMyFields(@p) ORDER BY name", ("p", Me));
        ViewBag.Interests = await Db.QueryAsync(Context_, "SELECT interest AS Interest FROM Student_Interest WHERE person_id = @p ORDER BY interest", ("p", Me));
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddInterest(string? interest)
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        interest = Clean(interest);
        var problem = await CheckTextAsync(("Interest", interest, 100, true));
        if (problem != null) return Back(nameof(Interests), null, false, problem);
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddInterest", ("person_id", Me), ("interest", interest)),
            "Interest added.", duplicateMessage: "You already listed this interest.");
        return RedirectToAction(nameof(Interests));
    }

    // GET: /StudentTools/Readiness?oppId=3
    public async Task<IActionResult> Readiness(int? oppId)
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        ViewBag.OppId = oppId;
        ViewBag.Opportunities = await Options("SELECT opp_id, title + ' (' + ISNULL([type], 'Opportunity') + ')' FROM Opportunity WHERE [status] = 'Open' ORDER BY title");
        if (oppId.HasValue)
        {
            var title = await Db.ScalarAsync<string>(Context_, "SELECT title FROM Opportunity WHERE opp_id = @o", ("o", oppId.Value));
            if (title == null) return NotFound();
            ViewBag.Title_ = title;
            ViewBag.Eligible = await Db.ScalarAsync<bool>(Context_, "SELECT dbo.CheckEligibility(@s, @o)", ("s", Me), ("o", oppId.Value));
            ViewBag.Match = await Db.ScalarAsync<decimal>(Context_, "SELECT dbo.GetSkillMatch(@s, @o)", ("s", Me), ("o", oppId.Value));
            ViewBag.RequiredSkills = await Db.ScalarAsync<int>(Context_, "SELECT COUNT(*) FROM Opp_Skill WHERE opp_id = @o", ("o", oppId.Value));
            ViewBag.Missing = await Db.QueryAsync(Context_,
                "SELECT M.requirement_type AS Kind, CASE WHEN M.requirement_type = 'Course' THEN C.code + ' - ' + C.title ELSE S.name END AS Name " +
                "FROM dbo.ViewMissingRequirements(@s, @o) M " +
                "LEFT JOIN Course C ON M.requirement_type = 'Course' AND C.course_id = M.requirement_id " +
                "LEFT JOIN Skill S ON M.requirement_type = 'Skill' AND S.skill_id = M.requirement_id ORDER BY M.requirement_type, Name",
                ("s", Me), ("o", oppId.Value));
            ViewBag.InProgram = await Db.ExistsAsync(Context_,
                "SELECT 1 FROM Opp_Eligible_Program E JOIN Student S ON S.program_id = E.program_id WHERE E.opp_id = @o AND S.person_id = @s", ("s", Me), ("o", oppId.Value));
        }
        return View();
    }

    // GET: /StudentTools/Thesis
    public async Task<IActionResult> Thesis()
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        ViewBag.HasThesis = await Db.ScalarAsync<bool>(Context_, "SELECT dbo.HasAcceptedThesis(@s)", ("s", Me));
        ViewBag.Topics = await Db.QueryAsync(Context_, "SELECT opp_id, title, match_score FROM dbo.RecommendThesisTopics(@s) ORDER BY match_score DESC, title", ("s", Me));
        return View();
    }

    // GET: /StudentTools/Equivalencies
    public async Task<IActionResult> Equivalencies()
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        ViewBag.Rows = await Db.QueryAsync(Context_,
            "SELECT HostCourse, HostCredits, GIUCourse, TransferredCredits, ApprovalStatus FROM dbo.ViewMyCourseEquivalencies(@s) ORDER BY HostCourse", ("s", Me));
        return View();
    }

    // GET: /StudentTools/Funding?type=Scholarship
    public async Task<IActionResult> Funding(string? type)
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        ViewBag.Types = await Options("SELECT DISTINCT [type], [type] FROM Funding_Opportunity WHERE [status] = 'Open' AND [type] IS NOT NULL ORDER BY [type]");
        ViewBag.Type = type;
        if (!string.IsNullOrWhiteSpace(type))
        {
            if (type.Length > 30) return Back(nameof(Funding), null, false, "Choose one of the funding types.");
            ViewBag.Rows = await Db.QueryAsync(Context_,
                "SELECT name AS Name, agency AS Agency, amount AS Amount, deadline AS Deadline, eligibility_conditions AS Conditions FROM dbo.BrowseFunding(@t) ORDER BY deadline",
                ("t", type));
        }
        return View();
    }

    // GET: /StudentTools/Documents?appId=7
    public async Task<IActionResult> Documents(int? appId)
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        ViewBag.AppId = appId;
        ViewBag.Applications = await Options(
            "SELECT A.app_id, O.title + ' (' + A.[status] + ')' FROM Application A JOIN Opportunity O ON O.opp_id = A.opp_id WHERE A.student_id = @s ORDER BY A.app_id DESC", ("s", Me));
        if (appId.HasValue)
        {
            if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Application WHERE app_id = @a AND student_id = @s", ("a", appId.Value), ("s", Me)))
                return NotFound();
            ViewBag.Rows = await Db.QueryAsync(Context_,
                "SELECT doc_type AS DocumentType, file_ref AS Reference, upload_date AS Uploaded FROM Application_Document WHERE app_id = @a ORDER BY doc_type", ("a", appId.Value));
            ViewBag.Status = await Db.ScalarAsync<string>(Context_, "SELECT [status] FROM Application WHERE app_id = @a", ("a", appId.Value));
        }
        ViewBag.DocumentTypes = DocumentTypes.Select(d => new SelectListItem(d, d)).ToList();
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> UploadDocument(int appId, string? docType, string? fileRef)
    {
        if (Gate(DevSession.RoleStudent) is { } denied) return denied;
        var route = new { appId };
        var status = await Db.ScalarAsync<string>(Context_, "SELECT [status] FROM Application WHERE app_id = @a AND student_id = @s", ("a", appId), ("s", Me));
        if (status == null) return NotFound();
        if (status is not ("Pending" or "Accepted"))
            return Back(nameof(Documents), route, false, $"Documents cannot be added to a {status.ToLowerInvariant()} application.");
        if (docType == null || !DocumentTypes.Contains(docType))
            return Back(nameof(Documents), route, false, "Choose the type of document.");
        fileRef = Clean(fileRef);
        if (fileRef == null) return Back(nameof(Documents), route, false, "Enter the link or file path of the document.");
        if (!CvReferenceValidator.TryNormalize(fileRef, out var normalized, out _) || normalized == null)
            return Back(nameof(Documents), route, false, "Enter the document as an http(s) link or a relative file path such as docs/transcript.pdf.");
        var problem = await CheckTextAsync(("Document reference", normalized, 300, true));
        if (problem != null) return Back(nameof(Documents), route, false, problem);
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.UploadApplicationDocument", ("app_id", appId), ("doc_type", docType), ("file_ref", normalized)),
            "Document added to your application.", duplicateMessage: "You already added a document of this type to this application.");
        return RedirectToAction(nameof(Documents), route);
    }
}
