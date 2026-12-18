using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Coordinators: dashboards for faculties, partner universities, mobility and applications.
public class InsightsController : PortalController
{
    public InsightsController(GIUGermanyConnectContext context, ILogger<InsightsController> logger)
        : base(context, logger) { }

    // GET: /Insights
    public async Task<IActionResult> Index(int? facultyId, int? top)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;

        var topN = Math.Clamp(top ?? 5, 1, 50);
        ViewBag.Top = topN;
        ViewBag.FacultyId = facultyId;
        ViewBag.Faculties = await Options("SELECT faculty_id, name FROM Faculty ORDER BY name");
        ViewBag.ApplicationStats = await Db.QueryAsync(Context_,
            "SELECT opportunity_type AS OpportunityType, pending_applications AS Pending, accepted_applications AS Accepted, rejected_applications AS Rejected " +
            "FROM dbo.GetApplicationStatsByType() ORDER BY opportunity_type");

        // Partner and mobility figures belong to cooperation coordinators, like the existing partner dashboard.
        var cooperation = HttpContext.Items["CooperationCoordinator"] is true;
        ViewBag.Cooperation = cooperation;
        if (cooperation)
        {
            ViewBag.TopPartners = await Db.QueryAsync(Context_,
                "SELECT PartnerUniversity, AcceptedStudents FROM dbo.GetTopPartners(@n) ORDER BY AcceptedStudents DESC, PartnerUniversity", ("n", topN));
            ViewBag.Ranking = await Db.QueryAsync(Context_,
                "SELECT ActivityRank AS [Rank], PartnerUniversity, TotalActivities FROM dbo.RankPartnersByActivity() ORDER BY ActivityRank, PartnerUniversity");
            ViewBag.Trend = await Db.QueryAsync(Context_,
                "SELECT [Year], NumberOfMobilities, ChangeFromPreviousYear FROM dbo.GetMobilityTrend() ORDER BY [Year]");
            if (facultyId.HasValue)
            {
                ViewBag.FacultyName = await Db.ScalarAsync<string>(Context_, "SELECT name FROM Faculty WHERE faculty_id = @f", ("f", facultyId.Value));
                ViewBag.Dashboard = await Db.QueryAsync(Context_, "SELECT * FROM dbo.GetFacultyDashboard(@f)", ("f", facultyId.Value));
            }
        }
        return View();
    }
}
