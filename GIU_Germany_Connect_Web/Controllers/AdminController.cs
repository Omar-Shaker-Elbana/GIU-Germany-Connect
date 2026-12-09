using System.Data;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class AdminController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public AdminController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    private bool IsAdmin() => HttpContext.Session.GetString(DevSession.Role) == DevSession.RoleAdmin;

    // Unauthenticated visitors go to the login page; logged-in users with another role get 403.
    // The app has no authentication scheme, so Forbid() would fail; return the status code directly.
    private IActionResult RequireAdmin()
    {
        if (IsAdmin()) return null!;
        if (HttpContext.Session.GetInt32(DevSession.PersonId) == null)
            return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });
        return StatusCode(StatusCodes.Status403Forbidden);
    }

    public IActionResult Index()
    {
        if (!IsAdmin()) return RequireAdmin();
        return View();
    }

    [HttpGet]
    public async Task<IActionResult> AddStudent()
    {
        if (!IsAdmin()) return RequireAdmin();
        await PopulateAddStudentOptionsAsync(null, null);
        return View(new AddStudentViewModel());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddStudent(AddStudentViewModel model)
    {
        if (!IsAdmin()) return RequireAdmin();

        if (!string.IsNullOrWhiteSpace(model.LanguageLevel)
            && !StudentProfileOptions.LanguageLevels.Contains(model.LanguageLevel))
        {
            ModelState.AddModelError(nameof(model.LanguageLevel),
                "Choose a language level from the list (A1 to C2), or leave it as Not set.");
        }

        if (model.ProgramId.HasValue
            && !await _context.Programs.AnyAsync(p => p.ProgramId == model.ProgramId.Value))
        {
            ModelState.AddModelError(nameof(model.ProgramId),
                "The selected program does not exist. Choose a program from the list.");
        }

        var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
            ("Full name", model.FullName),
            ("Email", model.Email),
            ("Phone", model.Phone),
            ("Student number", model.StudentNo),
            ("CV", model.Cv));
        SqlTextValidator.AddErrors(ModelState, unsupported);

        // Use the same CV rule as Student Profile Edit so both entry points agree.
        if (!CvReferenceValidator.TryNormalize(model.Cv, out var normalizedCv, out var cvError))
        {
            ModelState.AddModelError(nameof(model.Cv), cvError!);
        }
        else
        {
            model.Cv = normalizedCv;
        }

        if (!ModelState.IsValid)
        {
            await PopulateAddStudentOptionsAsync(model.ProgramId, model.LanguageLevel);
            return View(model);
        }

        return await CreateStudentAsync(model);
    }

    private async Task<IActionResult> CreateStudentAsync(AddStudentViewModel model)
    {
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.AddStudent";
            cmd.CommandType = CommandType.StoredProcedure;
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", model.FullName.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", model.Email.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone",
                string.IsNullOrWhiteSpace(model.Phone) ? DBNull.Value : model.Phone.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@student_no",
                string.IsNullOrWhiteSpace(model.StudentNo) ? DBNull.Value : model.StudentNo.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@current_semester",
                (object?)model.CurrentSemester ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@gpa",
                (object?)model.Gpa ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@language_level",
                string.IsNullOrWhiteSpace(model.LanguageLevel) ? DBNull.Value : model.LanguageLevel));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@cv",
                string.IsNullOrWhiteSpace(model.Cv) ? DBNull.Value : model.Cv.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@program_id",
                (object?)model.ProgramId ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", model.Password));

            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var success = !reader.IsDBNull(reader.GetOrdinal("Success")) && Convert.ToBoolean(reader["Success"]);
                var message = reader["Message"]?.ToString() ?? "";

                if (success)
                {
                    TempData["StatusMessage"] = message;
                    return RedirectToAction(nameof(Index));
                }

                ViewBag.Error = message;
            }
            else
            {
                ViewBag.Error = "The student account could not be created. Please check the details and try again.";
            }
        }
        catch (Exception)
        {
            // Do not expose raw database exception details to the user.
            ViewBag.Error = "The student account could not be created. Please check the details and try again.";
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        await PopulateAddStudentOptionsAsync(model.ProgramId, model.LanguageLevel);
        return View(nameof(AddStudent), model);
    }

    private async Task PopulateAddStudentOptionsAsync(int? selectedProgramId, string? selectedLanguageLevel)
    {
        var programs = await _context.Programs
            .AsNoTracking()
            .OrderBy(p => p.Name)
            .Select(p => new { p.ProgramId, Label = p.Name + " (" + p.DegreeLevel + ")" })
            .ToListAsync();

        ViewBag.Programs = new SelectList(programs, "ProgramId", "Label", selectedProgramId);
        ViewBag.LanguageLevels = new SelectList(StudentProfileOptions.LanguageLevels, selectedLanguageLevel);
    }

    [HttpGet]
    public async Task<IActionResult> AddGiuAcademic()
    {
        if (!IsAdmin()) return RequireAdmin();
        await PopulateGiuAcademicOptionsAsync(null);
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddGiuAcademic(string fullName, string email, string? phone, string? academicRank, int? deptId, string? password)
    {
        if (!IsAdmin()) return RequireAdmin();

        ValidateCommonPersonFields(fullName, email, phone, password);
        if (deptId.HasValue && !await _context.Departments.AnyAsync(d => d.DeptId == deptId.Value))
            ModelState.AddModelError("deptId", "The selected department does not exist.");

        var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
            ("Full name", fullName), ("Email", email), ("Phone", phone), ("Academic rank", academicRank));
        SqlTextValidator.AddErrors(ModelState, unsupported);

        if (!ModelState.IsValid)
        {
            ViewBag.Error = FirstModelError();
            await PopulateGiuAcademicOptionsAsync(deptId);
            return View();
        }

        return await ExecPersonProc("dbo.AddGIUAcademic", async cmd =>
        {
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", string.IsNullOrWhiteSpace(phone) ? DBNull.Value : phone.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@academic_rank", string.IsNullOrWhiteSpace(academicRank) ? DBNull.Value : academicRank.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@dept_id", (object?)deptId ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", password));
            await Task.CompletedTask;
        }, nameof(AddGiuAcademic), onError: async () => await PopulateGiuAcademicOptionsAsync(deptId));
    }

    private async Task PopulateGiuAcademicOptionsAsync(int? selectedDeptId)
    {
        var depts = await _context.Departments.AsNoTracking().OrderBy(d => d.Name)
            .Select(d => new { d.DeptId, Label = d.Name }).ToListAsync();
        ViewBag.Departments = new SelectList(depts, "DeptId", "Label", selectedDeptId);
    }

    [HttpGet]
    public async Task<IActionResult> AddPartnerProfessor()
    {
        if (!IsAdmin()) return RequireAdmin();
        await PopulatePartnerProfessorOptionsAsync(null);
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddPartnerProfessor(string fullName, string email, string? phone, string? title, int? pdeptId, string? password)
    {
        if (!IsAdmin()) return RequireAdmin();

        ValidateCommonPersonFields(fullName, email, phone, password);
        if (pdeptId.HasValue && !await _context.PartnerDepartments.AnyAsync(d => d.PdeptId == pdeptId.Value))
            ModelState.AddModelError("pdeptId", "The selected partner department does not exist.");

        var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
            ("Full name", fullName), ("Email", email), ("Phone", phone), ("Title", title));
        SqlTextValidator.AddErrors(ModelState, unsupported);

        if (!ModelState.IsValid)
        {
            ViewBag.Error = FirstModelError();
            await PopulatePartnerProfessorOptionsAsync(pdeptId);
            return View();
        }

        return await ExecPersonProc("dbo.AddPartnerProfessor", async cmd =>
        {
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", string.IsNullOrWhiteSpace(phone) ? DBNull.Value : phone.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@title", string.IsNullOrWhiteSpace(title) ? DBNull.Value : title.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@pdept_id", (object?)pdeptId ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", password));
            await Task.CompletedTask;
        }, nameof(AddPartnerProfessor), onError: async () => await PopulatePartnerProfessorOptionsAsync(pdeptId));
    }

    private async Task PopulatePartnerProfessorOptionsAsync(int? selectedPdeptId)
    {
        var depts = await _context.PartnerDepartments.AsNoTracking().OrderBy(d => d.Name)
            .Select(d => new { d.PdeptId, Label = d.Name }).ToListAsync();
        ViewBag.PartnerDepartments = new SelectList(depts, "PdeptId", "Label", selectedPdeptId);
    }

    [HttpGet]
    public IActionResult AddCompanyRep()
    {
        if (!IsAdmin()) return RequireAdmin();
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddCompanyRep(string fullName, string email, string? phone, string? companyName, string? sector, string? position, string? location, string? password)
    {
        if (!IsAdmin()) return RequireAdmin();

        ValidateCommonPersonFields(fullName, email, phone, password);
        var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
            ("Full name", fullName), ("Email", email), ("Phone", phone),
            ("Company name", companyName), ("Sector", sector), ("Position", position), ("Location", location));
        SqlTextValidator.AddErrors(ModelState, unsupported);

        if (!ModelState.IsValid)
        {
            ViewBag.Error = FirstModelError();
            return View();
        }

        return await ExecPersonProc("dbo.AddCompanyRep", async cmd =>
        {
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", string.IsNullOrWhiteSpace(phone) ? DBNull.Value : phone.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@company_name", string.IsNullOrWhiteSpace(companyName) ? DBNull.Value : companyName.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@sector", string.IsNullOrWhiteSpace(sector) ? DBNull.Value : sector.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@position", string.IsNullOrWhiteSpace(position) ? DBNull.Value : position.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@location", string.IsNullOrWhiteSpace(location) ? DBNull.Value : location.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", password));
            await Task.CompletedTask;
        }, nameof(AddCompanyRep));
    }

    private async Task<IActionResult> ExecPersonProc(string procName, Func<System.Data.Common.DbCommand, Task> addParams, string viewName, Func<Task>? onError = null)
    {
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = procName;
            cmd.CommandType = CommandType.StoredProcedure;
            await addParams(cmd);
            var hasRow = false;
            var success = false;
            var message = "";
            using (var reader = await cmd.ExecuteReaderAsync())
            {
                if (await reader.ReadAsync())
                {
                    hasRow = true;
                    success = !reader.IsDBNull(reader.GetOrdinal("Success")) && Convert.ToBoolean(reader["Success"]);
                    message = reader["Message"]?.ToString() ?? "";
                }
            }

            if (hasRow)
            {
                if (success) { TempData["StatusMessage"] = message; return RedirectToAction(nameof(Index)); }
                ViewBag.Error = message;
                if (onError != null) await onError();
                return View(viewName);
            }
        }
        catch (Exception)
        {
            ViewBag.Error = "The account could not be created. Please check the details and try again.";
            if (onError != null) await onError();
            return View(viewName);
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }
        ViewBag.Error = "Operation failed.";
        if (onError != null) await onError();
        return View(viewName);
    }

    private void ValidateCommonPersonFields(string? fullName, string? email, string? phone, string? password)
    {
        if (string.IsNullOrWhiteSpace(fullName)) ModelState.AddModelError("fullName", "Full name is required.");
        else if (fullName.Trim().Length > 150) ModelState.AddModelError("fullName", "Full name must be 150 characters or fewer.");

        if (string.IsNullOrWhiteSpace(email)) ModelState.AddModelError("email", "Email is required.");
        else if (email.Trim().Length > 150) ModelState.AddModelError("email", "Email must be 150 characters or fewer.");
        else if (!new System.ComponentModel.DataAnnotations.EmailAddressAttribute().IsValid(email.Trim()))
            ModelState.AddModelError("email", "Enter a valid email address.");

        if (!string.IsNullOrWhiteSpace(phone) && phone.Trim().Length > 30)
            ModelState.AddModelError("phone", "Phone must be 30 characters or fewer.");

        if (string.IsNullOrWhiteSpace(password)) ModelState.AddModelError("password", "Password is required.");
        else if (password.Length > 100) ModelState.AddModelError("password", "Password must be 100 characters or fewer.");
    }

    private string FirstModelError()
        => ModelState.Values.SelectMany(v => v.Errors).Select(e => e.ErrorMessage).FirstOrDefault()
           ?? "Please check the details and try again.";

    [HttpGet]
    public async Task<IActionResult> ViewPerson(int? personId, string? q)
    {
        if (!IsAdmin()) return RequireAdmin();

        // Simple lookup list/search so admin doesn't need to know ID.
        var peopleQuery = _context.People.AsNoTracking().AsQueryable();
        if (!string.IsNullOrWhiteSpace(q))
        {
            var term = q.Trim();
            peopleQuery = peopleQuery.Where(p => p.FullName.Contains(term) || p.Email.Contains(term));
        }
        ViewBag.People = await peopleQuery
            .OrderBy(p => p.FullName)
            .Take(20)
            .Select(p => new { p.PersonId, p.FullName, p.Email, p.AccountStatus })
            .ToListAsync();
        ViewBag.Query = q;

        if (personId == null) return View();

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "SELECT * FROM dbo.ViewPersonInfo(@person_id)";
            var p = cmd.CreateParameter();
            p.ParameterName = "@person_id";
            p.Value = personId.Value;
            cmd.Parameters.Add(p);
            var raw = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
            var found = false;
            using (var reader = await cmd.ExecuteReaderAsync())
            {
                if (await reader.ReadAsync())
                {
                    found = true;
                    for (int i = 0; i < reader.FieldCount; i++)
                        raw[reader.GetName(i)] = reader.IsDBNull(i) ? null : reader.GetValue(i);
                }
            }

            if (found)
            {

                var display = new List<KeyValuePair<string, string>>();
                string S(string key) => raw.TryGetValue(key, out var v) && v != null ? v.ToString() ?? "" : "";

                void Add(string label, string key, bool showEmpty = false)
                {
                    var val = S(key);
                    if (showEmpty || !string.IsNullOrWhiteSpace(val)) display.Add(new KeyValuePair<string,string>(label, val));
                }

                Add("Person ID", "person_id", true);
                Add("Full name", "full_name", true);
                Add("Email", "email", true);
                Add("Phone", "phone");
                Add("Account status", "account_status", true);
                Add("Profile picture", "profile_picture");

                // Show all roles (person may hold several).
                var roles = new List<string>();
                var personIdVal = personId.Value;
                if (await _context.SystemAdmins.AnyAsync(x => x.PersonId == personIdVal)) roles.Add("System Admin");
                if (await _context.Students.AnyAsync(x => x.PersonId == personIdVal)) roles.Add("Student");
                if (await _context.GiuAcademics.AnyAsync(x => x.PersonId == personIdVal)) roles.Add("GIU Academic");
                if (await _context.PartnerProfessors.AnyAsync(x => x.PersonId == personIdVal)) roles.Add("Partner Professor");
                if (await _context.CompanyReps.AnyAsync(x => x.PersonId == personIdVal)) roles.Add("Company Representative");
                if (await _context.Interviewers.AnyAsync(x => x.PersonId == personIdVal)) roles.Add("Interviewer");
                if (await _context.TopicProviders.AnyAsync(x => x.PersonId == personIdVal)) roles.Add("Topic Provider");
                display.Add(new KeyValuePair<string,string>("Roles", roles.Count > 0 ? string.Join(", ", roles) : S("person_role")));

                // Student details
                if (!string.IsNullOrWhiteSpace(S("student_no")) || roles.Contains("Student"))
                {
                    Add("Student number", "student_no");
                    Add("Current semester", "current_semester");
                    Add("GPA", "gpa");
                    Add("Language level", "language_level");

                    var programName = await _context.Students
                        .Where(s => s.PersonId == personIdVal)
                        .Select(s => s.Program != null ? s.Program.Name + " (" + s.Program.DegreeLevel + ")" : null)
                        .FirstOrDefaultAsync();
                    if (!string.IsNullOrWhiteSpace(programName)) display.Add(new KeyValuePair<string,string>("Program", programName));
                    else Add("Program ID", "program_id");

                    var cv = await _context.Students.Where(s => s.PersonId == personIdVal).Select(s => s.Cv).FirstOrDefaultAsync();
                    if (!string.IsNullOrWhiteSpace(cv)) display.Add(new KeyValuePair<string,string>("CV", cv));
                }

                // GIU academic details
                if (!string.IsNullOrWhiteSpace(S("academic_rank")) || roles.Contains("GIU Academic"))
                {
                    Add("Academic rank", "academic_rank");
                    var deptName = await _context.GiuAcademics
                        .Where(g => g.PersonId == personIdVal)
                        .Select(g => g.Dept != null ? g.Dept.Name : null)
                        .FirstOrDefaultAsync();
                    if (!string.IsNullOrWhiteSpace(deptName)) display.Add(new KeyValuePair<string,string>("Department", deptName));
                    else Add("Department ID", "dept_id");
                }

                // Partner professor details
                if (!string.IsNullOrWhiteSpace(S("title")) || roles.Contains("Partner Professor"))
                {
                    Add("Title", "title");
                    var pdeptName = await _context.PartnerProfessors
                        .Where(pp => pp.PersonId == personIdVal)
                        .Select(pp => pp.Pdept != null ? pp.Pdept.Name : null)
                        .FirstOrDefaultAsync();
                    if (!string.IsNullOrWhiteSpace(pdeptName)) display.Add(new KeyValuePair<string,string>("Partner department", pdeptName));
                    else Add("Partner department ID", "pdept_id");
                }

                // Company rep details
                if (!string.IsNullOrWhiteSpace(S("company_name")) || roles.Contains("Company Representative"))
                {
                    Add("Company name", "company_name");
                    Add("Sector", "sector");
                    Add("Position", "position");
                    Add("Location", "location");
                }

                // Interviewer
                if (!string.IsNullOrWhiteSpace(S("interviewer_id")) || roles.Contains("Interviewer"))
                {
                    Add("Interviewer ID", "interviewer_id");
                    Add("Interviewer role", "interviewer_role");
                }

                ViewBag.PersonInfo = display;
                ViewBag.PersonStatus = S("account_status");
            }
            else
            {
                ViewBag.Error = "Person not found.";
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.PersonId = personId;
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateAccountStatus(int personId, string accountStatus)
    {
        if (!IsAdmin()) return RequireAdmin();

        var allowed = new[] { "Active", "Inactive", "Suspended" };
        if (string.IsNullOrWhiteSpace(accountStatus) || !allowed.Contains(accountStatus))
        {
            TempData["ErrorMessage"] = "Status must be Active, Inactive, or Suspended.";
            return RedirectToAction(nameof(ViewPerson), new { personId });
        }

        var currentAdminId = HttpContext.Session.GetInt32(DevSession.PersonId);
        if (currentAdminId.HasValue && currentAdminId.Value == personId && accountStatus != "Active")
        {
            TempData["ErrorMessage"] = "You cannot suspend or deactivate your own admin account.";
            return RedirectToAction(nameof(ViewPerson), new { personId });
        }

        // Prevent suspending/deactivating the last remaining active admin.
        if (accountStatus != "Active")
        {
            var isTargetAdmin = await _context.SystemAdmins.AsNoTracking().AnyAsync(a => a.PersonId == personId);
            if (isTargetAdmin)
            {
                var activeAdminCount = await _context.SystemAdmins
                    .CountAsync(a => a.Person.AccountStatus == "Active");
                var targetIsActive = await _context.People
                    .Where(p => p.PersonId == personId)
                    .Select(p => p.AccountStatus == "Active")
                    .FirstOrDefaultAsync();
                if (targetIsActive && activeAdminCount <= 1)
                {
                    TempData["ErrorMessage"] = "You cannot suspend or deactivate the last active admin account.";
                    return RedirectToAction(nameof(ViewPerson), new { personId });
                }
            }
        }

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.UpdateAccountStatus";
            cmd.CommandType = CommandType.StoredProcedure;
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@person_id", personId));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@account_status", accountStatus));
            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var success = Convert.ToBoolean(reader["Success"]);
                var message = reader["Message"]?.ToString() ?? "";
                TempData[success ? "StatusMessage" : "ErrorMessage"] = message;
            }
        }
        catch (Exception)
        {
            TempData["ErrorMessage"] = "The account status could not be updated. Please try again.";
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        return RedirectToAction(nameof(ViewPerson), new { personId });
    }
}
