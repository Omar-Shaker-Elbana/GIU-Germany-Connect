using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class CoursesController : Controller
{
    private readonly GIUGermanyConnectContext _context;
    private readonly ILogger<CoursesController> _logger;

    public CoursesController(GIUGermanyConnectContext context, ILogger<CoursesController> logger)
    {
        _context = context;
        _logger = logger;
    }

    // Same dev-session idea as Component 3: read the role from the session.
    private string? GetRole() => HttpContext.Session.GetString(DevSession.Role);

    private bool IsAdmin() => GetRole() == DevSession.RoleAdmin;

    // Unauthenticated visitors go to the login page; logged-in users with another role get 403.
    private IActionResult? RequireAdmin()
    {
        if (IsAdmin()) return null;

        if (HttpContext.Session.GetInt32(DevSession.PersonId) == null)
            return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });

        return StatusCode(StatusCodes.Status403Forbidden);
    }

    private IActionResult RedirectToPickUser()
    {
        return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });
    }

    // GET: /Courses  (any logged-in role can browse the catalogue)
    public async Task<IActionResult> Index()
    {
        if (string.IsNullOrEmpty(GetRole())) return RedirectToPickUser();

        var query = _context.Courses
            .AsNoTracking()
            .Include(c => c.Program)
            .AsQueryable();

        // Students see courses for their own program/major; other roles see the full catalogue.
        if (GetRole() == DevSession.RoleStudent)
        {
            var personId = HttpContext.Session.GetInt32(DevSession.PersonId);
            var programId = personId.HasValue
                ? await _context.Students.AsNoTracking()
                    .Where(s => s.PersonId == personId.Value)
                    .Select(s => s.ProgramId)
                    .FirstOrDefaultAsync()
                : null;

            if (programId.HasValue)
            {
                query = query.Where(c => c.ProgramId == programId.Value);
                ViewBag.FilterNote = "Showing courses for your program.";
            }
            else
            {
                ViewBag.FilterNote = "Your profile has no program set, so the full course catalogue is shown.";
            }
        }

        var courses = await query.OrderBy(c => c.Code).ToListAsync();

        // Lets the view show the "Add Course" button to admins only.
        ViewBag.IsAdmin = IsAdmin();
        return View(courses);
    }

    // GET: /Courses/Details/5  (any logged-in role)
    public async Task<IActionResult> Details(int? id)
    {
        if (string.IsNullOrEmpty(GetRole())) return RedirectToPickUser();

        if (id == null) return NotFound();

        var course = await _context.Courses
            .AsNoTracking()
            .Include(c => c.Program)
            .FirstOrDefaultAsync(c => c.CourseId == id);

        if (course == null) return NotFound();

        return View(course);
    }

    // ---------------------------------------------------------------
    // System Admin adds a new course to a program  -> dbo.AddCourse
    // ---------------------------------------------------------------

    // GET: /Courses/Create
    public async Task<IActionResult> Create()
    {
        var denied = RequireAdmin();
        if (denied != null) return denied;

        await PopulatePrograms(null);
        return View(new AddCourseViewModel());
    }

    // POST: /Courses/Create
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(AddCourseViewModel model)
    {
        var denied = RequireAdmin();
        if (denied != null) return denied;

        if (ModelState.IsValid)
        {
            var code = model.Code.Trim();
            var title = model.Title.Trim();

            var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
                ("Course code", code),
                ("Course title", title));

            if (unsupported.Count > 0)
            {
                SqlTextValidator.AddErrors(ModelState, unsupported);
            }
            else if (!await _context.Programs.AnyAsync(p => p.ProgramId == model.ProgramId))
            {
                ModelState.AddModelError(nameof(model.ProgramId),
                    "The selected program does not exist. Choose a program from the list.");
            }
            else if (await _context.Courses.AnyAsync(c => c.Code == code))
            {
                ModelState.AddModelError(string.Empty,
                    "A course with this code already exists. Use a different course code.");
            }
            else
            {
                try
                {
                    await _context.Database.ExecuteSqlInterpolatedAsync(
                        $"EXEC dbo.AddCourse {code}, {title}, {model.CreditHours}, {model.Level}, {model.ProgramId}");

                    TempData["StatusMessage"] = $"Course '{code} - {title}' was added successfully.";
                    return RedirectToAction(nameof(Index));
                }
                catch (SqlException ex)
                {
                    // The Course table has a UNIQUE constraint on code, so duplicates land here.
                    SqlErrorHelper.LogUnexpected(_logger, ex, "AddCourse");
                    ModelState.AddModelError(string.Empty, SqlErrorHelper.Describe(ex,
                        "A course with this code already exists. Use a different course code.",
                        "The selected program does not exist, or a number is not allowed (credit hours must be between 1 and 30 and level must be between 1 and 10). Please correct it and try again."));
                }
            }
        }

        await PopulatePrograms(model.ProgramId);
        return View(model);
    }

    private async Task PopulatePrograms(int? selectedProgramId)
    {
        var programs = await _context.Programs
            .AsNoTracking()
            .OrderBy(p => p.Name)
            .Select(p => new { p.ProgramId, Label = p.Name + " (" + p.DegreeLevel + ")" })
            .ToListAsync();

        ViewBag.Programs = new SelectList(programs, "ProgramId", "Label", selectedProgramId);
    }
}
