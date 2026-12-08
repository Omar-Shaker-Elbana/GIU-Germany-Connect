using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Data.SqlClient;

namespace GIU_Germany_Connect_Web.Controllers;

public class ResearchController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public ResearchController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    private int? PersonId => HttpContext.Session.GetInt32(DevSession.PersonId);
    private string? Role => HttpContext.Session.GetString(DevSession.Role);

    public async Task<IActionResult> Index()
    {
        if (PersonId == null) return Unauthorized();
        if (Role == DevSession.RoleCoordinator)
        {
            var projects = await _context.GiuParticipates.Where(p => p.AcademicId == PersonId)
                .Include(p => p.Project).OrderByDescending(p => p.ProjectId).ToListAsync();
            return View(projects);
        }
        if (Role != DevSession.RolePartnerProfessor) return Unauthorized();

        ViewBag.Available = await _context.ResearchProjects
            .Where(p => (p.Status == "Active" || p.Status == "Planned") &&
                !p.PpParticipates.Any(m => m.PartnerProfId == PersonId))
            .OrderBy(p => p.Title).ToListAsync();
        var mine = await _context.Database.SqlQuery<ProjectSummary>($@"SELECT project, my_role AS MyRole,
            project_status AS ProjectStatus, research_area AS ResearchArea, number_of_outputs AS Outputs
            FROM dbo.ViewMyResearchProjects({PersonId}) ORDER BY project").ToListAsync();
        return View("Projects", mine);
    }

    private async Task LoadAgreements()
    {
        ViewBag.Agreements = await _context.ResearchAgreements.Include(r => r.Agreement)
            .OrderBy(r => r.Agreement.Title).ToListAsync();
    }

    public async Task<IActionResult> Create()
    {
        if (Role != DevSession.RoleCoordinator || PersonId == null) return Unauthorized();
        await LoadAgreements();
        return View(new CreateProjectViewModel());
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CreateProjectViewModel model)
    {
        if (Role != DevSession.RoleCoordinator || PersonId == null) return Unauthorized();
        if (model.EndDate < model.StartDate)
            ModelState.AddModelError(nameof(model.EndDate), "Choose an end date on or after the start date.");
        if (!await _context.ResearchAgreements.AnyAsync(r => r.AgreementId == model.AgreementId))
            ModelState.AddModelError(nameof(model.AgreementId), "Select a research agreement.");

        if (ModelState.IsValid)
        {
            try
            {
                await using var transaction = await _context.Database.BeginTransactionAsync();
                await _context.Database.ExecuteSqlInterpolatedAsync($@"EXEC dbo.CreateResearchProject
                    {model.Title.Trim()}, {model.Description.Trim()}, {model.StartDate}, {model.EndDate}, {model.AgreementId}, {PersonId}");
                await transaction.CommitAsync();
                TempData["StatusMessage"] = "Project created. You are the principal investigator.";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException)
            {
                ModelState.AddModelError("", "Could not save the project. Check the agreement and try again.");
            }
        }
        await LoadAgreements();
        return View(model);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Join(int id, string? role)
    {
        if (Role != DevSession.RolePartnerProfessor || PersonId == null) return Unauthorized();
        role = role?.Trim();
        if (string.IsNullOrEmpty(role) || role.Length > 50)
            TempData["ErrorMessage"] = "Enter a project role of up to 50 characters.";
        else if (!await _context.ResearchProjects.AnyAsync(p => p.ProjectId == id &&
            (p.Status == "Active" || p.Status == "Planned")))
            TempData["ErrorMessage"] = "This project is unavailable. Choose an active or planned project.";
        else
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.JoinResearchProject {PersonId}, {id}, {role}");
                TempData["StatusMessage"] = "You joined the project.";
            }
            catch (SqlException ex) when (ex.Number is 2627 or 2601)
            {
                TempData["ErrorMessage"] = "You already joined this project. See My projects below.";
            }
            catch (SqlException)
            {
                TempData["ErrorMessage"] = "Could not join this project. Refresh and try again.";
            }
        }
        return RedirectToAction(nameof(Index));
    }
}
