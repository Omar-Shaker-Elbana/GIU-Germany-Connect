using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// System Admin: the structure behind the academic catalogue (faculties, departments, fields,
// research areas, program classification, prerequisites and the partner side).
public class CatalogueSetupController : PortalController
{
    private static readonly string[] DegreeLevels = { "Bachelor", "Master", "PhD" };

    public CatalogueSetupController(GIUGermanyConnectContext context, ILogger<CatalogueSetupController> logger)
        : base(context, logger) { }

    // GET: /CatalogueSetup
    public async Task<IActionResult> Index()
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        ViewBag.Faculties = await Options("SELECT faculty_id, name FROM Faculty ORDER BY name");
        ViewBag.Fields = await Options("SELECT field_id, name FROM Field ORDER BY name");
        ViewBag.Programs = await Options("SELECT program_id, name + ' (' + ISNULL(degree_level, 'n/a') + ')' FROM Program ORDER BY name");
        ViewBag.Courses = await Options("SELECT course_id, code + ' - ' + title FROM Course ORDER BY code");
        ViewBag.PartnerUniversities = await Options("SELECT PU.uni_id, U.name FROM Partner_University PU JOIN University U ON U.uni_id = PU.uni_id ORDER BY U.name");
        ViewBag.PartnerDepartments = await Options(
            "SELECT PD.pdept_id, PD.name + ' - ' + U.name FROM Partner_Department PD JOIN University U ON U.uni_id = PD.partner_uni_id ORDER BY U.name, PD.name");
        ViewBag.DegreeLevels = DegreeLevels.Select(l => new Microsoft.AspNetCore.Mvc.Rendering.SelectListItem(l, l)).ToList();
        ViewBag.FacultySummary = await Db.QueryAsync(Context_,
            "SELECT F.name AS Faculty, COUNT(DISTINCT D.dept_id) AS Departments, COUNT(DISTINCT P.program_id) AS Programs " +
            "FROM Faculty F LEFT JOIN Department D ON D.faculty_id = F.faculty_id LEFT JOIN Program P ON P.dept_id = D.dept_id " +
            "GROUP BY F.faculty_id, F.name ORDER BY F.name");
        ViewBag.FieldSummary = await Db.QueryAsync(Context_,
            "SELECT Fd.name AS Field, COUNT(DISTINCT RA.area_id) AS ResearchAreas, COUNT(DISTINCT PF.program_id) AS Programs " +
            "FROM Field Fd LEFT JOIN Research_Area RA ON RA.field_id = Fd.field_id LEFT JOIN Program_Field PF ON PF.field_id = Fd.field_id " +
            "GROUP BY Fd.field_id, Fd.name ORDER BY Fd.name");
        return View();
    }

    private IActionResult Home() => RedirectToAction(nameof(Index));

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddFaculty(string? name, string? description)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        name = Clean(name); description = Clean(description);
        var problem = await CheckTextAsync(("Faculty name", name, 150, true), ("Description", description, 500, false));
        if (problem != null) return Back(nameof(Index), null, false, problem);
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Faculty WHERE name = @n", ("n", name)))
            return Back(nameof(Index), null, false, "A faculty with this name already exists.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddFaculty", ("name", name), ("description", description)), "Faculty added.");
        return Home();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddDepartment(string? name, string? description, int facultyId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        name = Clean(name); description = Clean(description);
        var problem = await CheckTextAsync(("Department name", name, 150, true), ("Description", description, 500, false));
        if (problem != null) return Back(nameof(Index), null, false, problem);
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Faculty WHERE faculty_id = @f", ("f", facultyId)))
            return Back(nameof(Index), null, false, "Choose the faculty the department belongs to.");
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Department WHERE name = @n AND faculty_id = @f", ("n", name), ("f", facultyId)))
            return Back(nameof(Index), null, false, "This faculty already has a department with this name.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddDepartment", ("name", name), ("description", description), ("faculty_id", facultyId)), "Department added.");
        return Home();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddField(string? name, string? description)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        name = Clean(name); description = Clean(description);
        var problem = await CheckTextAsync(("Field name", name, 100, true), ("Description", description, 500, false));
        if (problem != null) return Back(nameof(Index), null, false, problem);
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Field WHERE name = @n", ("n", name)))
            return Back(nameof(Index), null, false, "An academic field with this name already exists.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddField", ("name", name), ("description", description)), "Academic field added.");
        return Home();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddResearchArea(string? name, string? description, int fieldId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        name = Clean(name); description = Clean(description);
        var problem = await CheckTextAsync(("Research area name", name, 150, true), ("Description", description, 500, false));
        if (problem != null) return Back(nameof(Index), null, false, problem);
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Field WHERE field_id = @f", ("f", fieldId)))
            return Back(nameof(Index), null, false, "Choose the academic field of the research area.");
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Research_Area WHERE name = @n AND field_id = @f", ("n", name), ("f", fieldId)))
            return Back(nameof(Index), null, false, "This field already has a research area with this name.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddResearchArea", ("name", name), ("description", description), ("field_id", fieldId)), "Research area added.");
        return Home();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> ClassifyProgram(int programId, int fieldId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Program WHERE program_id = @p", ("p", programId)) ||
            !await Db.ExistsAsync(Context_, "SELECT 1 FROM Field WHERE field_id = @f", ("f", fieldId)))
            return Back(nameof(Index), null, false, "Choose both a program and an academic field.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.ClassifyProgram", ("program_id", programId), ("field_id", fieldId)),
            "Program classified under the field.", duplicateMessage: "This program is already classified under that field.");
        return Home();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddPrerequisite(int courseId, int prereqCourseId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        if (courseId == prereqCourseId && courseId != 0)
            return Back(nameof(Index), null, false, "A course cannot be its own prerequisite. Choose two different courses.");
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Course WHERE course_id = @c", ("c", courseId)) ||
            !await Db.ExistsAsync(Context_, "SELECT 1 FROM Course WHERE course_id = @c", ("c", prereqCourseId)))
            return Back(nameof(Index), null, false, "Choose both the course and its prerequisite.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddPrerequisite", ("course_id", courseId), ("prereq_course_id", prereqCourseId)),
            "Prerequisite recorded.", duplicateMessage: "This prerequisite is already recorded.");
        return Home();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddPartnerDepartment(string? name, string? description, int partnerUniId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        name = Clean(name); description = Clean(description);
        var problem = await CheckTextAsync(("Department name", name, 150, true), ("Description", description, 500, false));
        if (problem != null) return Back(nameof(Index), null, false, problem);
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Partner_University WHERE uni_id = @u", ("u", partnerUniId)))
            return Back(nameof(Index), null, false, "Choose the partner university.");
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Partner_Department WHERE name = @n AND partner_uni_id = @u", ("n", name), ("u", partnerUniId)))
            return Back(nameof(Index), null, false, "This partner university already has a department with this name.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddPartnerDepartment", ("name", name), ("description", description), ("partner_uni_id", partnerUniId)),
            "Partner department added.");
        return Home();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddPartnerProgram(string? name, string? degreeLevel, string? description, int pdeptId, int fieldId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        name = Clean(name); description = Clean(description);
        var problem = await CheckTextAsync(("Program name", name, 150, true), ("Description", description, 500, false));
        if (problem != null) return Back(nameof(Index), null, false, problem);
        if (degreeLevel == null || !DegreeLevels.Contains(degreeLevel))
            return Back(nameof(Index), null, false, "Choose Bachelor, Master or PhD as the degree level.");
        // The procedure writes the program and its field in two steps, so check both first.
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Partner_Department WHERE pdept_id = @d", ("d", pdeptId)) ||
            !await Db.ExistsAsync(Context_, "SELECT 1 FROM Field WHERE field_id = @f", ("f", fieldId)))
            return Back(nameof(Index), null, false, "Choose the partner department and the academic field.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddPartnerProgram",
                ("name", name), ("degree_level", degreeLevel), ("description", description), ("pdept_id", pdeptId), ("field_id", fieldId)),
            "Partner program added and classified.");
        return Home();
    }
}
