using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers
{
    public class OpportunitiesController : Controller
    {
        private readonly GIUGermanyConnectContext _context;

        public OpportunitiesController(GIUGermanyConnectContext context)
        {
            _context = context;
        }

        private string? GetRole() => HttpContext.Session.GetString(DevSession.Role);

        private bool IsStudent() => GetRole() == DevSession.RoleStudent;

        private bool IsCoordinator() => GetRole() == DevSession.RoleCoordinator;

        private bool IsTopicProvider() => GetRole() == DevSession.RoleTopicProvider;

        private bool CanManageOpportunityType(string? type)
        {
            return (IsCoordinator() && (type == "Short Program" || type == "Mobility Program") )
                || (IsTopicProvider() && type == "Thesis");
        }

        private bool CanCreateOpportunity() => IsCoordinator() || IsTopicProvider();

        private IActionResult RedirectToPickUser()
        {
            return RedirectToAction("PickUser", "Dev", new { returnUrl = Request.Path + Request.QueryString });
        }

        private void SetRoleViewData()
        {
            ViewBag.Role = GetRole();
            ViewBag.CanCreateOpportunity = CanCreateOpportunity();
        }

        private void SetTypeOptions(string? selectedType = null)
        {
            if (IsCoordinator())
            {
                ViewBag.TypeOptions = new SelectList(new[] { "Short Program", "Mobility Program" }, selectedType);
            }
            else if (IsTopicProvider())
            {
                ViewBag.TypeOptions = new SelectList(new[] { "Thesis" }, selectedType ?? "Thesis");
            }
        }

        // GET: Opportunities
        public async Task<IActionResult> Index()
        {
            var role = GetRole();
            if (string.IsNullOrEmpty(role))
            {
                return RedirectToPickUser();
            }

            IQueryable<Opportunity> query = _context.Opportunities
                .Include(o => o.Agreement)
                .Include(o => o.OfferedByRep);

            // Students can only browse/view opportunities; show open ones by default.
            if (IsStudent())
            {
                query = query.Where(o => o.Status == "Open");
            }

            var opportunities = await query
                .OrderByDescending(o => o.AppOpenDate)
                .ThenBy(o => o.Title)
                .ToListAsync();

            SetRoleViewData();
            return View(opportunities);
        }

        // GET: Opportunities/Details/5
        public async Task<IActionResult> Details(int? id)
        {
            var role = GetRole();
            if (string.IsNullOrEmpty(role))
            {
                return RedirectToPickUser();
            }

            if (id == null)
            {
                return NotFound();
            }

            var opportunity = await _context.Opportunities
                .Include(o => o.Agreement)
                .Include(o => o.OfferedByRep)
                .FirstOrDefaultAsync(o => o.OppId == id);

            if (opportunity == null)
            {
                return NotFound();
            }

            SetRoleViewData();
            ViewBag.CanManageThisOpportunity = CanManageOpportunityType(opportunity.Type);
            return View(opportunity);
        }

        // GET: Opportunities/Create
        public IActionResult Create()
        {
            if (!CanCreateOpportunity())
            {
                return GetRole() == null ? RedirectToPickUser() : Forbid();
            }

            var opportunity = new Opportunity
            {
                Type = IsCoordinator() ? "Short Program" : "Thesis",
                Status = "Open"
            };

            PopulateDropDowns(opportunity);
            SetRoleViewData();
            SetTypeOptions(opportunity.Type);
            return View(opportunity);
        }

        // POST: Opportunities/Create
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Create(
            [Bind("Title,Description,Type,Status,AppOpenDate,AppCloseDate,Capacity,LocationMode,AgreementId,OfferedByRepId")]
            Opportunity opportunity)
        {
            if (!CanCreateOpportunity())
            {
                return GetRole() == null ? RedirectToPickUser() : Forbid();
            }

            if (IsTopicProvider())
            {
                opportunity.Type = "Thesis";
            }
            else if (IsCoordinator())
            {
                var allowedTypes = new[] { "Short Program", "Mobility Program" };
                if (string.IsNullOrWhiteSpace(opportunity.Type) || !allowedTypes.Contains(opportunity.Type))
                {
                    ModelState.AddModelError(nameof(Opportunity.Type), "Coordinators can create only Short Program or Mobility Program opportunities.");
                }
            }

            if (ModelState.IsValid)
            {
                _context.Add(opportunity);
                await _context.SaveChangesAsync();
                return RedirectToAction(nameof(Index));
            }

            PopulateDropDowns(opportunity);
            SetRoleViewData();
            SetTypeOptions(opportunity.Type);
            return View(opportunity);
        }

        // GET: Opportunities/Edit/5
        public async Task<IActionResult> Edit(int? id)
        {
            if (id == null)
            {
                return NotFound();
            }

            var opportunity = await _context.Opportunities.FindAsync(id);
            if (opportunity == null)
            {
                return NotFound();
            }

            if (!CanManageOpportunityType(opportunity.Type))
            {
                return GetRole() == null ? RedirectToPickUser() : Forbid();
            }

            PopulateDropDowns(opportunity);
            SetRoleViewData();
            return View(opportunity);
        }

        // POST: Opportunities/Edit/5
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Edit(
            int id,
            [Bind("OppId,Title,Description,Status,AppOpenDate,AppCloseDate,Capacity,LocationMode,AgreementId,OfferedByRepId")]
            Opportunity opportunity)
        {
            if (id != opportunity.OppId)
            {
                return NotFound();
            }

            var existingOpportunity = await _context.Opportunities.FindAsync(id);
            if (existingOpportunity == null)
            {
                return NotFound();
            }

            if (!CanManageOpportunityType(existingOpportunity.Type))
            {
                return GetRole() == null ? RedirectToPickUser() : Forbid();
            }

            // Do not allow the submitted form to change the opportunity type.
            opportunity.Type = existingOpportunity.Type;

            if (ModelState.IsValid)
            {
                try
                {
                    _context.Entry(existingOpportunity).CurrentValues.SetValues(opportunity);
                    await _context.SaveChangesAsync();
                }
                catch (DbUpdateConcurrencyException)
                {
                    if (!OpportunityExists(opportunity.OppId))
                    {
                        return NotFound();
                    }

                    throw;
                }

                return RedirectToAction(nameof(Index));
            }

            PopulateDropDowns(opportunity);
            SetRoleViewData();
            return View(opportunity);
        }

        // GET: Opportunities/Delete/5
        public async Task<IActionResult> Delete(int? id)
        {
            if (id == null)
            {
                return NotFound();
            }

            var opportunity = await _context.Opportunities
                .Include(o => o.Agreement)
                .Include(o => o.OfferedByRep)
                .FirstOrDefaultAsync(o => o.OppId == id);

            if (opportunity == null)
            {
                return NotFound();
            }

            if (!CanManageOpportunityType(opportunity.Type))
            {
                return GetRole() == null ? RedirectToPickUser() : Forbid();
            }

            SetRoleViewData();
            return View(opportunity);
        }

        // POST: Opportunities/Delete/5
        [HttpPost, ActionName("Delete")]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> DeleteConfirmed(int id)
        {
            var opportunity = await _context.Opportunities.FindAsync(id);
            if (opportunity == null)
            {
                return NotFound();
            }

            if (!CanManageOpportunityType(opportunity.Type))
            {
                return GetRole() == null ? RedirectToPickUser() : Forbid();
            }

            _context.Opportunities.Remove(opportunity);
            await _context.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }

        private void PopulateDropDowns(Opportunity opportunity)
        {
            ViewData["AgreementId"] = new SelectList(
                _context.CooperationAgreements,
                "AgreementId",
                "AgreementId",
                opportunity.AgreementId);

            ViewData["OfferedByRepId"] = new SelectList(
                _context.CompanyReps,
                "PersonId",
                "PersonId",
                opportunity.OfferedByRepId);
        }

        private bool OpportunityExists(int id)
        {
            return _context.Opportunities.Any(o => o.OppId == id);
        }
    }
}
