using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using GIU_Germany_Connect_Web.Models;
using GIU_Germany_Connect_Web.Data;

public class CoursesController : Controller
{
    // Only these scalar columns are bound from the form (prevents overposting
    // of navigation properties such as Students, Opps, PrereqCourses, ...).
    private const string CreateFields = "Code,Title,CreditHours,Level,ProgramId";
    private const string EditFields = "CourseId,Code,Title,CreditHours,Level,ProgramId";

    private readonly GIUGermanyConnectContext _context;

    public CoursesController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    // GET: Courses
    public async Task<IActionResult> Index()
    {
        return View(await _context.Courses.AsNoTracking().OrderBy(c => c.Code).ToListAsync());
    }

    // GET: Courses/Details/5
    public async Task<IActionResult> Details(int? id)
    {
        if (id == null)
        {
            return NotFound();
        }

        var course = await _context.Courses.AsNoTracking()
            .FirstOrDefaultAsync(m => m.CourseId == id);
        if (course == null)
        {
            return NotFound();
        }

        return View(course);
    }

    // GET: Courses/Create
    public IActionResult Create()
    {
        return View();
    }

    // POST: Courses/Create
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create([Bind(CreateFields)] Course course)
    {
        if (ModelState.IsValid)
        {
            try
            {
                _context.Add(course);
                await _context.SaveChangesAsync();
                return RedirectToAction(nameof(Index));
            }
            catch (DbUpdateException)
            {
                // Typically a duplicate course code (UNIQUE) or a ProgramId that does not exist (FK).
                ModelState.AddModelError(string.Empty,
                    "Could not save the course. Make sure the code is unique and the Program ID exists.");
            }
        }
        return View(course);
    }

    // GET: Courses/Edit/5
    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null)
        {
            return NotFound();
        }

        var course = await _context.Courses.FindAsync(id);
        if (course == null)
        {
            return NotFound();
        }
        return View(course);
    }

    // POST: Courses/Edit/5
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, [Bind(EditFields)] Course course)
    {
        if (id != course.CourseId)
        {
            return NotFound();
        }

        if (ModelState.IsValid)
        {
            try
            {
                _context.Update(course);
                await _context.SaveChangesAsync();
                return RedirectToAction(nameof(Index));
            }
            catch (DbUpdateConcurrencyException)
            {
                if (!CourseExists(course.CourseId))
                {
                    return NotFound();
                }
                throw;
            }
            catch (DbUpdateException)
            {
                ModelState.AddModelError(string.Empty,
                    "Could not save the course. Make sure the code is unique and the Program ID exists.");
            }
        }
        return View(course);
    }

    // GET: Courses/Delete/5
    public async Task<IActionResult> Delete(int? id)
    {
        if (id == null)
        {
            return NotFound();
        }

        var course = await _context.Courses.AsNoTracking()
            .FirstOrDefaultAsync(m => m.CourseId == id);
        if (course == null)
        {
            return NotFound();
        }

        return View(course);
    }

    // POST: Courses/Delete/5
    [HttpPost, ActionName("Delete")]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> DeleteConfirmed(int id)
    {
        var course = await _context.Courses.FindAsync(id);
        if (course == null)
        {
            return RedirectToAction(nameof(Index));
        }

        try
        {
            _context.Courses.Remove(course);
            await _context.SaveChangesAsync();
        }
        catch (DbUpdateException)
        {
            // The course is still referenced (prerequisites, opportunities, equivalencies, students).
            _context.ChangeTracker.Clear();
            ModelState.AddModelError(string.Empty,
                "This course cannot be deleted because other records still reference it.");
            return View("Delete", course);
        }

        return RedirectToAction(nameof(Index));
    }

    private bool CourseExists(int id)
    {
        return _context.Courses.Any(e => e.CourseId == id);
    }
}
