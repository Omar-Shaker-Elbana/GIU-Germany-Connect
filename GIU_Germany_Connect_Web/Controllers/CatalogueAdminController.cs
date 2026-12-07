using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class CatalogueAdminController : Controller
{
    private readonly GIUGermanyConnectContext _context;
    private readonly ILogger<CatalogueAdminController> _logger;

    public CatalogueAdminController(GIUGermanyConnectContext context, ILogger<CatalogueAdminController> logger)
    {
        _context = context;
        _logger = logger;
    }

    // Same idea as CurrentStudentId() in Component 3: read the dev session, only Admin may enter.
    private bool IsAdmin()
    {
        return HttpContext.Session.GetString(DevSession.Role) == DevSession.RoleAdmin;
    }

    private IActionResult RedirectToPickUser()
    {
        return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });
    }

    // GET: /CatalogueAdmin  (landing page: links to Add Program, Add Partner University and Courses/Create)
    public IActionResult Index()
    {
        if (!IsAdmin()) return RedirectToPickUser();
        return View();
    }

    // ---------------------------------------------------------------
    // a) Add a new degree program to a department  -> dbo.AddProgram
    // ---------------------------------------------------------------

    // GET: /CatalogueAdmin/AddProgram
    public async Task<IActionResult> AddProgram()
    {
        if (!IsAdmin()) return RedirectToPickUser();

        await PopulateDepartments(null);
        return View(new AddProgramViewModel());
    }

    // POST: /CatalogueAdmin/AddProgram
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddProgram(AddProgramViewModel model)
    {
        if (!IsAdmin()) return RedirectToPickUser();

        if (ModelState.IsValid)
        {
            var name = model.Name.Trim();
            var degreeLevel = model.DegreeLevel.Trim();

            // The table has no UNIQUE constraint on program name, so we check for duplicates here.
            var alreadyExists = await _context.Programs
                .AnyAsync(p => p.Name == name && p.DeptId == model.DeptId);

            if (alreadyExists)
            {
                ModelState.AddModelError(string.Empty,
                    "This department already has a program with that name. Use a different name or choose another department.");
            }
            else
            {
                try
                {
                    await _context.Database.ExecuteSqlInterpolatedAsync(
                        $"EXEC dbo.AddProgram {name}, {degreeLevel}, {model.TotalCreditHours}, {model.Description}, {model.DeptId}");

                    TempData["StatusMessage"] = $"Program '{name}' was added successfully.";
                    return RedirectToAction(nameof(AddProgram));
                }
                catch (SqlException ex)
                {
                    SqlErrorHelper.LogUnexpected(_logger, ex, "AddProgram");
                    ModelState.AddModelError(string.Empty, SqlErrorHelper.Describe(ex,
                        "This program already exists. Use a different name.",
                        "The selected department does not exist, or the degree level or credit hours are not allowed. Please correct them and try again."));
                }
            }
        }

        await PopulateDepartments(model.DeptId);
        return View(model);
    }

    // ---------------------------------------------------------------
    // c) Add a new partner university  -> dbo.AddPartnerUniversity
    // ---------------------------------------------------------------

    // GET: /CatalogueAdmin/AddPartnerUniversity
    public IActionResult AddPartnerUniversity()
    {
        if (!IsAdmin()) return RedirectToPickUser();

        PopulateStatusOptions(null);
        return View(new AddPartnerUniversityViewModel());
    }

    // POST: /CatalogueAdmin/AddPartnerUniversity
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddPartnerUniversity(AddPartnerUniversityViewModel model)
    {
        if (!IsAdmin()) return RedirectToPickUser();

        if (ModelState.IsValid)
        {
            var name = model.Name.Trim();
            var country = model.Country.Trim();
            var city = model.City.Trim();
            var status = model.PartnershipStatus.Trim();

            // The table has no UNIQUE constraint on university name, so we check for duplicates here.
            var alreadyExists = await _context.Universities
                .AnyAsync(u => u.Name == name && u.Country == country);

            if (alreadyExists)
            {
                ModelState.AddModelError(string.Empty,
                    "A university with that name already exists in that country. Check the name and country.");
            }
            else
            {
                try
                {
                    await _context.Database.ExecuteSqlInterpolatedAsync(
                        $"EXEC dbo.AddPartnerUniversity {name}, {country}, {city}, {model.Description}, {status}, {model.ContactInfo}");

                    TempData["StatusMessage"] = $"Partner university '{name}' was added successfully.";
                    return RedirectToAction(nameof(AddPartnerUniversity));
                }
                catch (SqlException ex)
                {
                    SqlErrorHelper.LogUnexpected(_logger, ex, "AddPartnerUniversity");
                    ModelState.AddModelError(string.Empty, SqlErrorHelper.Describe(ex,
                        "This university already exists.",
                        "One of the values is not allowed. Please check the form and try again."));
                }
            }
        }

        PopulateStatusOptions(model.PartnershipStatus);
        return View(model);
    }

    // ---------------------------------------------------------------
    // Dropdown helpers (same idea as PopulateDropDowns in OpportunitiesController)
    // ---------------------------------------------------------------

    private async Task PopulateDepartments(int? selectedDeptId)
    {
        var departments = await _context.Departments
            .AsNoTracking()
            .OrderBy(d => d.Name)
            .ToListAsync();

        ViewBag.Departments = new SelectList(departments, "DeptId", "Name", selectedDeptId);
        ViewBag.DegreeLevels = new SelectList(new[] { "Bachelor", "Master", "PhD" });
    }

    private void PopulateStatusOptions(string? selectedStatus)
    {
        ViewBag.StatusOptions = new SelectList(new[] { "Active", "Pending", "Inactive" }, selectedStatus);
    }
}