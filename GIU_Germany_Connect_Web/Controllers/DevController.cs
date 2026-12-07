using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class DevController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public DevController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    // GET: /Dev/PickUser
    public async Task<IActionResult> PickUser(string? returnUrl)
    {
        var model = new DevPickUserViewModel
        {
            ReturnUrl = returnUrl,
            CurrentPersonId = HttpContext.Session.GetInt32(DevSession.PersonId),
            CurrentRole = HttpContext.Session.GetString(DevSession.Role),
            CurrentName = HttpContext.Session.GetString(DevSession.DisplayName),
            Students = await _context.Students
                .AsNoTracking()
                .Include(s => s.Person)
                .OrderBy(s => s.Person.FullName)
                .Select(s => new DevUserOption
                {
                    PersonId = s.PersonId,
                    Label = $"{s.Person.FullName} ({s.Person.Email})"
                })
                .ToListAsync(),
            TopicProviders = await _context.TopicProviders
                .AsNoTracking()
                .Include(t => t.Person)
                .OrderBy(t => t.Person.FullName)
                .Select(t => new DevUserOption
                {
                    PersonId = t.PersonId,
                    Label = $"{t.Person.FullName} ({t.Person.Email})"
                })
                .ToListAsync(),
            Admins = await _context.People
                .AsNoTracking()
                .OrderBy(p => p.FullName)
                .Select(p => new DevUserOption
                {
                    PersonId = p.PersonId,
                    Label = $"{p.FullName} ({p.Email})"
                })
                .ToListAsync(),
            Coordinators = await _context.GiuAcademics
                .AsNoTracking()
                .Include(a => a.Person)
                .OrderBy(a => a.Person.FullName)
                .Select(a => new DevUserOption
                {
                    PersonId = a.PersonId,
                    Label = $"{a.Person.FullName} ({a.Person.Email})"
                })
                .ToListAsync()
        };

        return View(model);
    }

    // POST: /Dev/PickUser
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> PickUser(int personId, string role, string? returnUrl)
    {
        var allowedRoles = new[] { DevSession.RoleStudent, DevSession.RoleTopicProvider, DevSession.RoleCoordinator, DevSession.RoleAdmin };
        if (!allowedRoles.Contains(role))
        {
            ModelState.AddModelError(string.Empty, "Invalid role.");
            return await PickUser(returnUrl);
        }

        var person = await _context.People.AsNoTracking().FirstOrDefaultAsync(p => p.PersonId == personId);
        if (person == null)
        {
            ModelState.AddModelError(string.Empty, "Selected person was not found.");
            return await PickUser(returnUrl);
        }

        bool existsInRole = role switch
        {
            DevSession.RoleStudent => await _context.Students.AsNoTracking().AnyAsync(s => s.PersonId == personId),
            DevSession.RoleTopicProvider => await _context.TopicProviders.AsNoTracking().AnyAsync(t => t.PersonId == personId),
            DevSession.RoleCoordinator => await _context.GiuAcademics.AsNoTracking().AnyAsync(a => a.PersonId == personId),
            DevSession.RoleAdmin => true, // stub: there is no admin table yet, so any existing person can act as admin
            _ => false
        };

        if (!existsInRole)
        {
            ModelState.AddModelError(string.Empty, "Selected person does not match the chosen role.");
            return await PickUser(returnUrl);
        }

        HttpContext.Session.SetInt32(DevSession.PersonId, personId);
        HttpContext.Session.SetString(DevSession.Role, role);
        HttpContext.Session.SetString(DevSession.DisplayName, person.FullName);

        if (!string.IsNullOrWhiteSpace(returnUrl) && Url.IsLocalUrl(returnUrl))
        {
            return Redirect(returnUrl);
        }

        TempData["StatusMessage"] = $"Acting as {person.FullName} ({role}).";
        return RedirectToAction(nameof(PickUser));
    }

    // POST: /Dev/Clear
    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult Clear(string? returnUrl)
    {
        HttpContext.Session.Clear();

        if (!string.IsNullOrWhiteSpace(returnUrl) && Url.IsLocalUrl(returnUrl))
        {
            return Redirect(returnUrl);
        }

        return RedirectToAction(nameof(PickUser));
    }
}
