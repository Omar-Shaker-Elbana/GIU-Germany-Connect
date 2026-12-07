using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class StudentProfileController : Controller
{
    private static readonly string[] LanguageLevels = StudentProfileOptions.LanguageLevels;

    private readonly GIUGermanyConnectContext _context;
    private readonly ILogger<StudentProfileController> _logger;

    public StudentProfileController(GIUGermanyConnectContext context, ILogger<StudentProfileController> logger)
    {
        _context = context;
        _logger = logger;
    }

    // Copied from StudentApplicationsController: only a logged-in (dev session) student may enter.
    private int? CurrentStudentId()
    {
        var role = HttpContext.Session.GetString(DevSession.Role);
        if (role != DevSession.RoleStudent) return null;
        return HttpContext.Session.GetInt32(DevSession.PersonId);
    }

    private IActionResult RedirectToPickUser()
    {
        return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });
    }

    // Unauthenticated visitors go to the login page; logged-in users with another role get 403.
    private IActionResult RequireStudentAccess()
    {
        if (HttpContext.Session.GetInt32(DevSession.PersonId) == null)
            return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });

        return StatusCode(StatusCodes.Status403Forbidden);
    }

    // ---------------------------------------------------------------
    // a) View my profile (program, department, faculty)  -> dbo.ViewMyProfile
    // ---------------------------------------------------------------

    // GET: /StudentProfile
    public async Task<IActionResult> Index()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RequireStudentAccess();

        var profile = await LoadProfile(studentId.Value);
        if (profile == null)
        {
            // The view must check "Model == null" and show ViewBag.ErrorMessage.
            ViewBag.ErrorMessage = "Your student profile could not be found. Please contact a System Admin.";
        }

        return View(profile);
    }

    // ---------------------------------------------------------------
    // b) Update current semester, language level and CV  -> dbo.UpdateStudentProfile
    // ---------------------------------------------------------------

    // GET: /StudentProfile/Edit
    public async Task<IActionResult> Edit()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RequireStudentAccess();

        var profile = await LoadProfile(studentId.Value);
        if (profile == null)
        {
            TempData["ErrorMessage"] = "Your profile could not be loaded, so it cannot be edited. Please contact a System Admin.";
            return RedirectToAction(nameof(Index));
        }

        var model = new UpdateStudentProfileViewModel
        {
            CurrentSemester = profile.CurrentSemester ?? 1,
            LanguageLevel = profile.LanguageLevel ?? string.Empty,
            Cv = profile.Cv
        };

        SetLanguageLevels(model.LanguageLevel);
        return View(model);
    }

    // POST: /StudentProfile/Edit
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(UpdateStudentProfileViewModel model)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RequireStudentAccess();

        if (!LanguageLevels.Contains(model.LanguageLevel))
        {
            ModelState.AddModelError(nameof(model.LanguageLevel), "Choose a language level from the list (A1 to C2).");
        }

        // The CV is either an http/https link or a relative file path (for example cv/my_cv.pdf).
        // Anything else with a colon (javascript:, data:, C:\...) is rejected so it can never be stored
        // and later rendered as a clickable link.
        if (!string.IsNullOrWhiteSpace(model.Cv))
        {
            var cv = model.Cv.Trim();
            var isWebLink = Uri.TryCreate(cv, UriKind.Absolute, out var cvUri)
                            && (cvUri.Scheme == Uri.UriSchemeHttp || cvUri.Scheme == Uri.UriSchemeHttps);

            if (!isWebLink && cv.Contains(':'))
            {
                ModelState.AddModelError(nameof(model.Cv), "Enter the CV as an http(s) link or a relative file path such as cv/my_cv.pdf.");
            }
            else
            {
                model.Cv = cv;
            }
        }
        else
        {
            // An empty value clears the stored CV instead of saving an empty string.
            model.Cv = null;
            ModelState.Remove(nameof(model.Cv));
        }

        if (ModelState.IsValid)
        {
            var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(_context, ("CV", model.Cv));
            if (unsupported.Count > 0)
            {
                SqlTextValidator.AddErrors(ModelState, unsupported);
            }
            else
            {
                try
                {
                    var rowsAffected = await _context.Database.ExecuteSqlInterpolatedAsync(
                        $"EXEC dbo.UpdateStudentProfile {studentId.Value}, {model.CurrentSemester}, {model.LanguageLevel}, {model.Cv}");

                    // The procedure itself now throws when no student matches; keep the row-count check
                    // as a second safety net so the page never reports a false success.
                    if (rowsAffected == 0)
                    {
                        ModelState.AddModelError(string.Empty, "No student record was found for your account, so nothing was updated.");
                    }
                    else
                    {
                        TempData["StatusMessage"] = "Your profile was updated successfully.";
                        return RedirectToAction(nameof(Index));
                    }
                }
                catch (SqlException ex)
                {
                    SqlErrorHelper.LogUnexpected(_logger, ex, "UpdateStudentProfile");
                    ModelState.AddModelError(string.Empty, SqlErrorHelper.Describe(ex,
                        "This update conflicts with an existing record.",
                        "The current semester must be between 1 and 20, and the language level must be A1, A2, B1, B2, C1 or C2. Please correct it and try again."));
                }
            }
        }

        SetLanguageLevels(model.LanguageLevel);
        return View(model);
    }

    // ---------------------------------------------------------------
    // c) Record the courses I completed  -> dbo.AddCompletedCourse
    // ---------------------------------------------------------------

    // GET: /StudentProfile/CompletedCourses
    public async Task<IActionResult> CompletedCourses()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var student = await _context.Students
            .AsNoTracking()
            .Include(s => s.Courses)
            .FirstOrDefaultAsync(s => s.PersonId == studentId.Value);

        if (student == null) return RedirectToPickUser();

        // Only offer courses the student has not recorded yet.
        var completedIds = student.Courses.Select(c => c.CourseId).ToList();

        var available = await _context.Courses
            .AsNoTracking()
            .Where(c => !completedIds.Contains(c.CourseId))
            .OrderBy(c => c.Code)
            .Select(c => new { c.CourseId, Label = c.Code + " - " + c.Title })
            .ToListAsync();

        ViewBag.AvailableCourses = new SelectList(available, "CourseId", "Label");

        // Model = the courses the student already completed.
        return View(student.Courses.OrderBy(c => c.Code).ToList());
    }

    // POST: /StudentProfile/AddCompletedCourse
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddCompletedCourse(int courseId)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"EXEC dbo.AddCompletedCourse {studentId.Value}, {courseId}");

            TempData["StatusMessage"] = "Course recorded as completed.";
        }
        catch (SqlException ex)
        {
            SqlErrorHelper.LogUnexpected(_logger, ex, "AddCompletedCourse");
            TempData["ErrorMessage"] = SqlErrorHelper.Describe(ex,
                "You have already recorded this course as completed.",
                "That course does not exist. Choose a course from the list.");
        }

        return RedirectToAction(nameof(CompletedCourses));
    }

    // ---------------------------------------------------------------
    // d) Record the skills I have  -> dbo.AddMySkill
    // ---------------------------------------------------------------

    // GET: /StudentProfile/Skills
    public async Task<IActionResult> Skills()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var student = await _context.Students
            .AsNoTracking()
            .Include(s => s.Skills)
            .FirstOrDefaultAsync(s => s.PersonId == studentId.Value);

        if (student == null) return RedirectToPickUser();

        // Only offer skills the student has not recorded yet.
        var mySkillIds = student.Skills.Select(s => s.SkillId).ToList();

        var available = await _context.Skills
            .AsNoTracking()
            .Where(s => !mySkillIds.Contains(s.SkillId))
            .OrderBy(s => s.Name)
            .Select(s => new { s.SkillId, Label = s.Name + " (" + s.Category + ")" })
            .ToListAsync();

        ViewBag.AvailableSkills = new SelectList(available, "SkillId", "Label");

        // Model = the skills the student already has.
        return View(student.Skills.OrderBy(s => s.Name).ToList());
    }

    // POST: /StudentProfile/AddSkill
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddSkill(int skillId)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        try
        {
            await _context.Database.ExecuteSqlInterpolatedAsync(
                $"EXEC dbo.AddMySkill {studentId.Value}, {skillId}");

            TempData["StatusMessage"] = "Skill added to your profile.";
        }
        catch (SqlException ex)
        {
            SqlErrorHelper.LogUnexpected(_logger, ex, "AddMySkill");
            TempData["ErrorMessage"] = SqlErrorHelper.Describe(ex,
                "You have already added this skill.",
                "That skill does not exist. Choose a skill from the list.");
        }

        return RedirectToAction(nameof(Skills));
    }

    // ---------------------------------------------------------------
    // Helpers
    // ---------------------------------------------------------------

    // Calls the Milestone 2 function dbo.ViewMyProfile. Columns are aliased so they match the
    // property names of StudentProfileViewModel. Returns null if the function returns no row.
    private async Task<StudentProfileViewModel?> LoadProfile(int studentId)
    {
        var rows = await _context.Database
            .SqlQuery<StudentProfileViewModel>($@"
                SELECT person_id AS PersonId, full_name AS FullName, email AS Email, phone AS Phone,
                       account_status AS AccountStatus, student_no AS StudentNo,
                       current_semester AS CurrentSemester, gpa AS Gpa, language_level AS LanguageLevel,
                       cv AS Cv, program AS Program, department AS Department, faculty AS Faculty
                FROM dbo.ViewMyProfile({studentId})")
            .ToListAsync();

        return rows.FirstOrDefault();
    }

    private void SetLanguageLevels(string? selected)
    {
        ViewBag.LanguageLevels = new SelectList(LanguageLevels, selected);
    }
}