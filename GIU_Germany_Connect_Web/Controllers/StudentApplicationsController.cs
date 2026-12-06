using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class StudentApplicationsController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public StudentApplicationsController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    private int? CurrentStudentId()
    {
        var role = HttpContext.Session.GetString(DevSession.Role);
        if (role != DevSession.RoleStudent) return null;
        return HttpContext.Session.GetInt32(DevSession.PersonId);
    }

    private IActionResult RedirectToPickUser()
    {
        return RedirectToAction("PickUser", "Dev", new { returnUrl = Request.Path + Request.QueryString });
    }

    // GET: /StudentApplications?type=Thesis
    public async Task<IActionResult> Index(string? type)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var types = await _context.Opportunities
            .AsNoTracking()
            .Where(o => o.Status == "Open" && o.Type != null)
            .Select(o => o.Type!)
            .Distinct()
            .OrderBy(t => t)
            .ToListAsync();

        var query = _context.Opportunities
            .AsNoTracking()
            .Where(o => o.Status == "Open");

        if (!string.IsNullOrWhiteSpace(type))
        {
            query = query.Where(o => o.Type == type);
        }

        var opportunities = await query
            .OrderBy(o => o.AppCloseDate)
            .ThenBy(o => o.Title)
            .ToListAsync();

        ViewBag.SelectedType = type;
        ViewBag.Types = types;
        ViewBag.StudentId = studentId.Value;
        return View(opportunities);
    }

    // GET: /StudentApplications/Eligible
    public async Task<IActionResult> Eligible()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        // ViewEligibleOpportunities returns Opportunity-shaped rows (o.*).
        var opportunities = await _context.Opportunities
            .FromSqlInterpolated($"SELECT * FROM dbo.ViewEligibleOpportunities({studentId.Value})")
            .AsNoTracking()
            .ToListAsync();

        ViewBag.StudentId = studentId.Value;
        return View(opportunities);
    }

    // GET: /StudentApplications/Details/5
    public async Task<IActionResult> Details(int? id)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        if (id == null) return NotFound();

        var opportunity = await _context.Opportunities
            .AsNoTracking()
            .Include(o => o.Agreement)
            .Include(o => o.OfferedByRep)
            .Include(o => o.OppLanguageReqs)
            .Include(o => o.Courses)
            .Include(o => o.Skills)
            .Include(o => o.Programs)
            .Include(o => o.Fields)
            .Include(o => o.OppRelevantDates)
            .Include(o => o.ShortProgram)
            .Include(o => o.ThesisTopic)
            .Include(o => o.MobilityProgram)
            .FirstOrDefaultAsync(o => o.OppId == id);

        if (opportunity == null) return NotFound();

        var alreadyApplied = await _context.Applications
            .AsNoTracking()
            .AnyAsync(a => a.StudentId == studentId.Value && a.OppId == id.Value);

        ViewBag.StudentId = studentId.Value;
        ViewBag.AlreadyApplied = alreadyApplied;
        return View(opportunity);
    }

    // POST: /StudentApplications/Apply
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Apply(int oppId, string? info)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var opportunity = await _context.Opportunities.AsNoTracking().FirstOrDefaultAsync(o => o.OppId == oppId);
        if (opportunity == null) return NotFound();

        if (!string.Equals(opportunity.Status, "Open", StringComparison.OrdinalIgnoreCase))
        {
            TempData["ErrorMessage"] = "Cannot apply: this opportunity is not open.";
            return RedirectToAction(nameof(Details), new { id = oppId });
        }

        var alreadyApplied = await _context.Applications.AnyAsync(a => a.StudentId == studentId.Value && a.OppId == oppId);
        if (alreadyApplied)
        {
            TempData["ErrorMessage"] = "You have already applied for this opportunity.";
            return RedirectToAction(nameof(Details), new { id = oppId });
        }

        var isEligible = await _context.Opportunities
            .FromSqlInterpolated($"SELECT * FROM dbo.ViewEligibleOpportunities({studentId.Value})")
            .AsNoTracking()
            .AnyAsync(o => o.OppId == oppId);

        if (!isEligible)
        {
            TempData["ErrorMessage"] = "Cannot apply: you are not eligible for this opportunity.";
            return RedirectToAction(nameof(Details), new { id = oppId });
        }

        var application = new Application
        {
            StudentId = studentId.Value,
            OppId = oppId,
            AppDate = DateOnly.FromDateTime(DateTime.Today),
            Status = "Pending",
            Info = info
        };

        _context.Applications.Add(application);
        await _context.SaveChangesAsync();

        TempData["StatusMessage"] = "Application submitted successfully.";
        return RedirectToAction(nameof(MyApplications));
    }

    // GET: /StudentApplications/MyApplications
    public async Task<IActionResult> MyApplications()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var applications = await _context.Applications
            .AsNoTracking()
            .Include(a => a.Opp)
            .Include(a => a.Interviews)
            .Where(a => a.StudentId == studentId.Value)
            .OrderByDescending(a => a.AppDate)
            .ThenByDescending(a => a.AppId)
            .ToListAsync();

        ViewBag.StudentId = studentId.Value;
        return View(applications);
    }

    // POST: /StudentApplications/Withdraw
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Withdraw(int appId)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var application = await _context.Applications
            .FirstOrDefaultAsync(a => a.AppId == appId && a.StudentId == studentId.Value);

        if (application == null)
        {
            TempData["ErrorMessage"] = "Application not found.";
            return RedirectToAction(nameof(MyApplications));
        }

        if (!string.Equals(application.Status, "Pending", StringComparison.OrdinalIgnoreCase))
        {
            TempData["ErrorMessage"] = "Only pending applications can be withdrawn.";
            return RedirectToAction(nameof(MyApplications));
        }

        application.Status = "Withdrawn";
        await _context.SaveChangesAsync();

        TempData["StatusMessage"] = "Application withdrawn successfully.";
        return RedirectToAction(nameof(MyApplications));
    }
}
