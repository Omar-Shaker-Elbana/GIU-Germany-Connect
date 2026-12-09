using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class ReportsController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public ReportsController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    private bool IsCoordinator => HttpContext.Session.GetInt32(DevSession.PersonId) != null &&
        HttpContext.Session.GetString(DevSession.Role) == DevSession.RoleCoordinator;

    public async Task<IActionResult> Partners()
    {
        if (!IsCoordinator || HttpContext.Items["CooperationCoordinator"] is not true) return Unauthorized();
        return View(await _context.Database.SqlQuery<PartnerSummary>(
            $"SELECT * FROM dbo.GetPartnerDashboard() ORDER BY PartnerUniversity").ToListAsync());
    }

    public async Task<IActionResult> FillRates()
    {
        if (!IsCoordinator) return Unauthorized();
        return View(await _context.Database.SqlQuery<FillRate>($@"SELECT o.title, f.type, f.capacity,
            f.accepted_applications AS Accepted, f.fill_percentage AS Percentage
            FROM dbo.GetOpportunityFillRates() f JOIN Opportunity o ON o.opp_id = f.opportunity
            ORDER BY f.fill_percentage DESC, o.title").ToListAsync());
    }
}
