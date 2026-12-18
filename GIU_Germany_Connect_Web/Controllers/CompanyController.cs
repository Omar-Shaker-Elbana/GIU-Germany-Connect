using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Company representatives: company profile and industry placements.
public class CompanyController : PortalController
{
    public CompanyController(GIUGermanyConnectContext context, ILogger<CompanyController> logger)
        : base(context, logger) { }

    // GET: /Company/Profile
    public async Task<IActionResult> Profile()
    {
        if (Gate(DevSession.RoleCompanyRep) is { } denied) return denied;
        var profile = await Db.QueryAsync(Context_,
            "SELECT P.full_name, P.email, C.company_name, C.sector, C.position, C.[location] FROM Company_Rep C JOIN Person P ON P.person_id = C.person_id WHERE C.person_id = @me", ("me", Me));
        if (profile.IsEmpty) return NotFound();
        ViewBag.Profile = profile;
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Profile(string? companyName, string? sector, string? position, string? location)
    {
        if (Gate(DevSession.RoleCompanyRep) is { } denied) return denied;
        companyName = Clean(companyName); sector = Clean(sector); position = Clean(position); location = Clean(location);
        var problem = await CheckTextAsync(("Company name", companyName, 150, true), ("Sector", sector, 100, true),
            ("Position", position, 100, true), ("Location", location, 100, true));
        if (problem != null) return Back(nameof(Profile), null, false, problem);
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.UpdateCompanyProfile",
                ("person_id", Me), ("company_name", companyName), ("sector", sector), ("position", position), ("location", location)),
            "Company details updated.");
        return RedirectToAction(nameof(Profile));
    }

    // GET: /Company/Placements
    public async Task<IActionResult> Placements()
    {
        if (Gate(DevSession.RoleCompanyRep) is { } denied) return denied;
        ViewBag.Summary = await Db.QueryAsync(Context_,
            "SELECT opportunity AS Placement, [Status], Capacity, applications AS Applications, accepted_students AS AcceptedStudents FROM dbo.ViewMyPlacements(@me) ORDER BY opportunity", ("me", Me));
        ViewBag.Mine = await Db.QueryAsync(Context_,
            "SELECT opp_id, title, [status] FROM Opportunity WHERE offered_by_rep_id = @me ORDER BY title", ("me", Me));
        ViewBag.Offerable = await Options(
            "SELECT opp_id, title + ' (' + ISNULL([type], 'Opportunity') + ')' FROM Opportunity WHERE [status] = 'Open' AND offered_by_rep_id IS NULL ORDER BY title");
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Offer(int oppId)
    {
        if (Gate(DevSession.RoleCompanyRep) is { } denied) return denied;
        // The procedure would take over a placement another company offers, so only unclaimed open opportunities qualify.
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Opportunity WHERE opp_id = @o AND [status] = 'Open' AND offered_by_rep_id IS NULL", ("o", oppId)))
            return Back(nameof(Placements), null, false, "Choose an open opportunity that no company offers yet.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.OfferPlacement", ("opp_id", oppId), ("offered_by_rep_id", Me)),
            "The opportunity is now offered as your placement.");
        return RedirectToAction(nameof(Placements));
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Close(int oppId)
    {
        if (Gate(DevSession.RoleCompanyRep) is { } denied) return denied;
        // The procedure only prints a message when the placement is not yours, so check here.
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Opportunity WHERE opp_id = @o AND offered_by_rep_id = @me", ("o", oppId), ("me", Me)))
            return Back(nameof(Placements), null, false, "You can only close placements you offer.");
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Opportunity WHERE opp_id = @o AND [status] = 'Closed'", ("o", oppId)))
            return Back(nameof(Placements), null, false, "This placement is already closed.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.ClosePlacement", ("opp_id", oppId), ("offered_by_rep_id", Me)),
            "The placement is closed to new applications.");
        return RedirectToAction(nameof(Placements));
    }

    // GET: /Company/Applicants/5
    public async Task<IActionResult> Applicants(int id)
    {
        if (Gate(DevSession.RoleCompanyRep) is { } denied) return denied;
        var title = await Db.ScalarAsync<string>(Context_, "SELECT title FROM Opportunity WHERE opp_id = @o AND offered_by_rep_id = @me", ("o", id), ("me", Me));
        if (title == null) return StatusCode(StatusCodes.Status403Forbidden, "Access denied: you can only see applicants of placements you offer.");
        ViewBag.PlacementTitle = title;
        ViewBag.Match = await Db.QueryAsync(Context_,
            "SELECT P.full_name AS Applicant, A.[status] AS ApplicationStatus, dbo.GetSkillMatch(A.student_id, @o) AS SkillMatchPercent " +
            "FROM Application A JOIN Person P ON P.person_id = A.student_id WHERE A.opp_id = @o ORDER BY SkillMatchPercent DESC, P.full_name", ("o", id));
        ViewBag.Details = await Db.QueryAsync(Context_,
            "SELECT applicant AS Applicant, program AS Program, gpa AS Gpa, skill AS Skill, application_status AS ApplicationStatus " +
            "FROM dbo.ViewPlacementApplicants(@o, @me) ORDER BY applicant, skill", ("o", id), ("me", Me));
        ViewBag.RequiredSkills = await Db.ScalarAsync<int>(Context_, "SELECT COUNT(*) FROM Opp_Skill WHERE opp_id = @o", ("o", id));
        return View();
    }
}
