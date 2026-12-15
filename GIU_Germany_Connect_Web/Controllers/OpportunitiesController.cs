using System.Data;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Rendering;
using Microsoft.EntityFrameworkCore;
using GIU_Germany_Connect_Web.Helpers;
using Microsoft.Data.SqlClient;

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
        private bool CanCreateOpportunity() => IsCoordinator() || IsTopicProvider();

        private bool CanManageOpportunityType(string? type)
        {
            return (IsCoordinator() && (type == "Short Program" || type == "Mobility Program"))
                || (IsTopicProvider() && type == "Thesis");
        }

        private IActionResult RedirectToPickUser()
        {
            return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });
        }

        private void SetRoleViewData()
        {
            ViewBag.Role = GetRole();
            ViewBag.CanCreateOpportunity = CanCreateOpportunity();
        }

        private async Task PopulateDropDownsAsync(Opportunity? opportunity = null, int? hostUniId = null)
        {
            var agreements = await _context.CooperationAgreements.AsNoTracking()
                .Select(a => new { a.AgreementId }).ToListAsync();
            ViewData["AgreementId"] = new SelectList(agreements, "AgreementId", "AgreementId", opportunity?.AgreementId);

            var reps = await _context.CompanyReps.AsNoTracking()
                .Select(r => new { r.PersonId }).ToListAsync();
            ViewData["OfferedByRepId"] = new SelectList(reps, "PersonId", "PersonId", opportunity?.OfferedByRepId);

            var unis = await _context.Universities.AsNoTracking()
                .Select(u => new { u.UniId, u.Name }).ToListAsync();
            ViewBag.HostUniId = new SelectList(unis, "UniId", "Name", hostUniId);

            var programs = await _context.Programs.AsNoTracking()
                .Select(p => new { p.ProgramId, p.Name }).ToListAsync();
            ViewBag.EligiblePrograms = new MultiSelectList(programs, "ProgramId", "Name");
        }

        private void SetTypeOptions(string? selectedType = null)
        {
            if (IsCoordinator())
                ViewBag.TypeOptions = new SelectList(new[] { "Short Program", "Mobility Program" }, selectedType);
            else if (IsTopicProvider())
                ViewBag.TypeOptions = new SelectList(new[] { "Thesis" }, selectedType ?? "Thesis");
        }

        // GET: Opportunities
        // Coordinator: lists opportunities (no dedicated M2 list proc exists; uses table read mapped to existing Opportunity model).
        public async Task<IActionResult> Index()
        {
            var role = GetRole();
            if (string.IsNullOrEmpty(role)) return RedirectToPickUser();
            // Students browse via StudentApplications.
            if (IsStudent()) return RedirectToAction("Index", "StudentApplications");
            if (!IsCoordinator() && !IsTopicProvider()) return RedirectToAction("Index", "Home");

            if (IsTopicProvider())
            {
                var providerId = HttpContext.Session.GetInt32(DevSession.PersonId);
                if (providerId == null) return RedirectToPickUser();

                var topics = new List<Opportunity>();
                var conn = _context.Database.GetDbConnection();
                await _context.Database.OpenConnectionAsync();
                try
                {
                    using var cmd = conn.CreateCommand();
                    cmd.CommandText = "SELECT opp_id, topic, status FROM dbo.ViewMySubmittedTopics(@provider_id)";
                    var p = cmd.CreateParameter();
                    p.ParameterName = "@provider_id";
                    p.Value = providerId.Value;
                    cmd.Parameters.Add(p);
                    using var reader = await cmd.ExecuteReaderAsync();
                    while (await reader.ReadAsync())
                    {
                        topics.Add(new Opportunity
                        {
                            OppId = Convert.ToInt32(reader["opp_id"]),
                            Title = reader["topic"]?.ToString() ?? string.Empty,
                            Type = "Thesis",
                            Status = reader["status"]?.ToString() ?? string.Empty,
                            AppOpenDate = default,
                            AppCloseDate = default
                        });
                    }
                }
                finally
                {
                    await _context.Database.CloseConnectionAsync();
                }

                SetRoleViewData();
                ViewBag.IsTopicProviderList = true;
                return View(topics);
            }
            var opportunities = new List<Opportunity>();
            var connMgmt = _context.Database.GetDbConnection();
            await _context.Database.OpenConnectionAsync();
            try
            {
                using var cmd = connMgmt.CreateCommand();
                cmd.CommandText = "SELECT opp_id, title, type, status, app_open_date, app_close_date, remaining_capacity, location_mode FROM dbo.BrowseOpenOpportunities('__ALL__') ORDER BY app_open_date DESC, title";
                using var reader = await cmd.ExecuteReaderAsync();
                while (await reader.ReadAsync())
                {
                    opportunities.Add(new Opportunity
                    {
                        OppId = Convert.ToInt32(reader["opp_id"]),
                        Title = reader["title"]?.ToString() ?? string.Empty,
                        Type = reader["type"] == DBNull.Value ? null : reader["type"]?.ToString(),
                        Status = reader["status"]?.ToString() ?? string.Empty,
                        AppOpenDate = reader["app_open_date"] is DateOnly d1 ? d1 : DateOnly.FromDateTime((DateTime)reader["app_open_date"]),
                        AppCloseDate = reader["app_close_date"] is DateOnly d2 ? d2 : DateOnly.FromDateTime((DateTime)reader["app_close_date"]),
                        Capacity = reader["remaining_capacity"] == DBNull.Value ? null : Convert.ToInt32(reader["remaining_capacity"]),
                        LocationMode = reader["location_mode"] == DBNull.Value ? null : reader["location_mode"]?.ToString()
                    });
                }
            }
            finally
            {
                await _context.Database.CloseConnectionAsync();
            }

            SetRoleViewData();
            ViewBag.IsTopicProviderList = false;
            return View(opportunities);
        }

        // GET: Opportunities/Details/5
        public async Task<IActionResult> Details(int? id)
        {
            var role = GetRole();
            if (string.IsNullOrEmpty(role)) return RedirectToPickUser();
            if (id == null) return NotFound();

            Opportunity? opportunity = await LoadOpportunityDetailsAsync(id.Value);
            if (opportunity == null) return NotFound();

            // Students should use StudentApplications details.
            if (IsStudent()) return RedirectToAction("Details", "StudentApplications", new { id });
            if (!IsCoordinator() && !IsTopicProvider()) return RedirectToAction("Index", "Home");

            SetRoleViewData();
            ViewBag.CanManageThisOpportunity = CanManageOpportunityType(opportunity.Type);
            return View(opportunity);
        }

        private async Task<Opportunity?> LoadOpportunityDetailsAsync(int oppId)
        {
            Opportunity? opportunity = null;
            var conn = _context.Database.GetDbConnection();
            await _context.Database.OpenConnectionAsync();
            try
            {
                using var cmd = conn.CreateCommand();
                cmd.CommandText = "SELECT * FROM dbo.ViewOpportunityDetails(@opp_id)";
                var p = cmd.CreateParameter();
                p.ParameterName = "@opp_id";
                p.Value = oppId;
                cmd.Parameters.Add(p);

                using var reader = await cmd.ExecuteReaderAsync();
                if (await reader.ReadAsync())
                {
                    opportunity = new Opportunity
                    {
                        OppId = Convert.ToInt32(reader["opp_id"]),
                        Title = reader["title"]?.ToString() ?? string.Empty,
                        Description = reader["description"] == DBNull.Value ? null : reader["description"]?.ToString(),
                        Type = reader["type"] == DBNull.Value ? null : reader["type"]?.ToString(),
                        Status = reader["status"]?.ToString() ?? string.Empty,
                        AppOpenDate = reader["app_open_date"] is DateOnly d1 ? d1 : DateOnly.FromDateTime((DateTime)reader["app_open_date"]),
                        AppCloseDate = reader["app_close_date"] is DateOnly d2 ? d2 : DateOnly.FromDateTime((DateTime)reader["app_close_date"]),
                        Capacity = reader["capacity"] == DBNull.Value ? null : Convert.ToInt32(reader["capacity"]),
                        LocationMode = reader["location_mode"] == DBNull.Value ? null : reader["location_mode"]?.ToString(),
                        AgreementId = reader["agreement_id"] == DBNull.Value ? null : Convert.ToInt32(reader["agreement_id"]),
                        OfferedByRepId = reader["offered_by_rep_id"] == DBNull.Value ? null : Convert.ToInt32(reader["offered_by_rep_id"])
                    };

                    ViewBag.FieldName = reader["field_name"] == DBNull.Value ? null : reader["field_name"]?.ToString();
                    ViewBag.ProgramName = reader["program_name"] == DBNull.Value ? null : reader["program_name"]?.ToString();
                    ViewBag.PrerequisiteCourse = reader["prerequisite_course"] == DBNull.Value ? null : reader["prerequisite_course"]?.ToString();
                    ViewBag.SkillName = reader["skill_name"] == DBNull.Value ? null : reader["skill_name"]?.ToString();
                    ViewBag.LanguageReq = reader["language_req"] == DBNull.Value ? null : reader["language_req"]?.ToString();
                    ViewBag.ShortDuration = reader["short_duration"] == DBNull.Value ? null : reader["short_duration"]?.ToString();
                    ViewBag.ShortLocation = reader["short_location"] == DBNull.Value ? null : reader["short_location"]?.ToString();
                    ViewBag.HostingArrangements = reader["hosting_arrangements"] == DBNull.Value ? null : reader["hosting_arrangements"]?.ToString();
                    ViewBag.ShortHostUniId = reader["short_host_uni_id"] == DBNull.Value ? null : (int?)Convert.ToInt32(reader["short_host_uni_id"]);
                    ViewBag.MobilityType = reader["mobility_type"] == DBNull.Value ? null : reader["mobility_type"]?.ToString();
                    ViewBag.MobilityDuration = reader["mobility_duration"] == DBNull.Value ? null : reader["mobility_duration"]?.ToString();
                    ViewBag.SendingUniId = reader["sending_uni_id"] == DBNull.Value ? null : (int?)Convert.ToInt32(reader["sending_uni_id"]);
                    ViewBag.MobilityHostUniId = reader["mobility_host_uni_id"] == DBNull.Value ? null : (int?)Convert.ToInt32(reader["mobility_host_uni_id"]);
                    ViewBag.ExpectedOutcomes = reader["expected_outcomes"] == DBNull.Value ? null : reader["expected_outcomes"]?.ToString();
                    ViewBag.FundingInfo = reader["funding_info"] == DBNull.Value ? null : reader["funding_info"]?.ToString();
                    ViewBag.TravelInfo = reader["travel_info"] == DBNull.Value ? null : reader["travel_info"]?.ToString();
                    ViewBag.AccommodationInfo = reader["accommodation_info"] == DBNull.Value ? null : reader["accommodation_info"]?.ToString();
                    ViewBag.ProviderId = reader["provider_id"] == DBNull.Value ? null : (int?)Convert.ToInt32(reader["provider_id"]);
                    ViewBag.SupervisorId = reader["supervisor_id"] == DBNull.Value ? null : (int?)Convert.ToInt32(reader["supervisor_id"]);
                    ViewBag.CoSupervisorId = reader["co_supervisor_id"] == DBNull.Value ? null : (int?)Convert.ToInt32(reader["co_supervisor_id"]);
                }
            }
            finally
            {
                await _context.Database.CloseConnectionAsync();
            }

            return opportunity;
        }

        // GET: Opportunities/Create
        public async Task<IActionResult> Create()
        {
            if (!CanCreateOpportunity()) return GetRole() == null ? RedirectToPickUser() : StatusCode(403);

            var opportunity = new Opportunity
            {
                Type = IsCoordinator() ? "Short Program" : "Thesis",
                Status = "Open",
                AppOpenDate = DateOnly.FromDateTime(DateTime.Today)
            };
            await PopulateDropDownsAsync(opportunity);
            SetRoleViewData();
            SetTypeOptions(opportunity.Type);
            return View(opportunity);
        }

        // POST: Opportunities/Create
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Create(
            [Bind("Title,Description,Type,Status,AppOpenDate,AppCloseDate,Capacity,LocationMode,AgreementId,OfferedByRepId")] Opportunity opportunity,
            string? duration, string? location, string? hostingArrangements, int? hostUniId,
            string? mobilityType, string? mobilityDuration, int? sendingUniId, int? mobilityHostUniId,
            string? expectedOutcomes, string? fundingInfo, string? travelInfo, string? accommodationInfo,
            int? supervisorId, int? coSupervisorId,
            List<int>? eligibleProgramIds)
        {
            if (!CanCreateOpportunity()) return GetRole() == null ? RedirectToPickUser() : StatusCode(403);

            if (IsTopicProvider()) opportunity.Type = "Thesis";
            else if (IsCoordinator())
            {
                var allowedTypes = new[] { "Short Program", "Mobility Program" };
                if (string.IsNullOrWhiteSpace(opportunity.Type) || !allowedTypes.Contains(opportunity.Type))
                    ModelState.AddModelError(nameof(Opportunity.Type), "Coordinators can create only Short Program or Mobility Program opportunities.");
            }

            opportunity.Status = "Open";
            ModelState.Remove(nameof(Opportunity.Status));

            if (opportunity.AppOpenDate == default || opportunity.AppCloseDate == default)
                ModelState.AddModelError(string.Empty, "Application open and close dates are required.");
            else if (opportunity.AppCloseDate < opportunity.AppOpenDate)
                ModelState.AddModelError(string.Empty, "The application close date cannot be before the open date.");

            if (IsCoordinator() && (eligibleProgramIds == null || eligibleProgramIds.Count == 0))
                ModelState.AddModelError(string.Empty, "Select at least one eligible program, otherwise no student will see this opportunity under Eligible Opportunities.");

            if (opportunity.Capacity != null && opportunity.Capacity <= 0)
                ModelState.AddModelError(string.Empty, "Capacity must be a positive number.");

            try
            {
            if (ModelState.IsValid && IsCoordinator() && opportunity.Type == "Short Program")
            {
                if (opportunity.AgreementId == null || hostUniId == null || string.IsNullOrWhiteSpace(duration) || string.IsNullOrWhiteSpace(location))
                    ModelState.AddModelError(string.Empty, "Short Program requires agreement, host university, duration, and location.");
                else
                {
                    await _context.Database.ExecuteSqlInterpolatedAsync($@"EXEC dbo.CreateShortProgram
                        @title={opportunity.Title}, @description={opportunity.Description}, @app_open_date={opportunity.AppOpenDate},
                        @app_close_date={opportunity.AppCloseDate}, @capacity={opportunity.Capacity}, @location_mode={opportunity.LocationMode},
                        @agreement_id={opportunity.AgreementId}, @duration={duration}, @location={location},
                        @hosting_arrangements={hostingArrangements}, @host_uni_id={hostUniId},
                        @eligible_program_ids={string.Join(",", eligibleProgramIds!)}");
                    TempData["StatusMessage"] = "Short program created successfully.";
                    return RedirectToAction(nameof(Index));
                }
            }

            if (ModelState.IsValid && IsCoordinator() && opportunity.Type == "Mobility Program")
            {
                if (opportunity.AgreementId == null || sendingUniId == null || mobilityHostUniId == null
                    || string.IsNullOrWhiteSpace(mobilityType) || string.IsNullOrWhiteSpace(mobilityDuration))
                    ModelState.AddModelError(string.Empty, "Mobility Program requires agreement, mobility type, duration, sending university, and host university.");
                else
                {
                    await _context.Database.ExecuteSqlInterpolatedAsync($@"EXEC dbo.CreateMobilityProgram
                        @title={opportunity.Title}, @description={opportunity.Description}, @app_open_date={opportunity.AppOpenDate},
                        @app_close_date={opportunity.AppCloseDate}, @capacity={opportunity.Capacity}, @location_mode={opportunity.LocationMode},
                        @agreement_id={opportunity.AgreementId}, @mobility_type={mobilityType}, @duration={mobilityDuration},
                        @sending_uni_id={sendingUniId}, @host_uni_id={mobilityHostUniId},
                        @eligible_program_ids={string.Join(",", eligibleProgramIds!)}");
                    TempData["StatusMessage"] = "Mobility program created successfully.";
                    return RedirectToAction(nameof(Index));
                }
            }

            if (ModelState.IsValid && IsTopicProvider())
            {
                var providerId = HttpContext.Session.GetInt32(DevSession.PersonId);
                if (providerId == null || opportunity.AgreementId == null)
                    ModelState.AddModelError(string.Empty, "Thesis topic requires a selected topic provider (session) and agreement.");
                else if (supervisorId != null && !await _context.GiuAcademics.AnyAsync(a => a.PersonId == supervisorId.Value))
                    ModelState.AddModelError(string.Empty, "The selected supervisor does not exist. Choose a GIU academic from the list.");
                else if (coSupervisorId != null && !await _context.PartnerProfessors.AnyAsync(p => p.PersonId == coSupervisorId.Value))
                    ModelState.AddModelError(string.Empty, "The selected co-supervisor does not exist. Choose a partner professor from the list.");
                else
                {
                    await _context.Database.ExecuteSqlInterpolatedAsync($@"EXEC dbo.SubmitThesisTopic
                        @provider_id={providerId.Value}, @title={opportunity.Title}, @description={opportunity.Description},
                        @app_open_date={opportunity.AppOpenDate}, @app_close_date={opportunity.AppCloseDate}, @capacity={opportunity.Capacity},
                        @location_mode={opportunity.LocationMode}, @agreement_id={opportunity.AgreementId},
                        @expected_outcomes={expectedOutcomes}, @funding_info={fundingInfo}, @travel_info={travelInfo},
                        @accommodation_info={accommodationInfo}, @supervisor_id={supervisorId}, @co_supervisor_id={coSupervisorId}");
                    TempData["StatusMessage"] = "Thesis topic submitted successfully.";
                    return RedirectToAction(nameof(Index));
                }
            }
            }
            catch (SqlException ex)
            {
                ModelState.AddModelError(string.Empty, SqlErrorHelper.Describe(ex,
                    "This opportunity already exists.",
                    "A value is not allowed. Check that the close date is on or after the open date, capacity is above 0, and the selected agreement, university and people exist."));
            }

            await PopulateDropDownsAsync(opportunity, hostUniId);
            SetRoleViewData();
            SetTypeOptions(opportunity.Type);
            return View(opportunity);
        }

        // GET: Opportunities/Edit/5
        public async Task<IActionResult> Edit(int? id)
        {
            if (id == null) return NotFound();
            var opportunity = await LoadOpportunityDetailsAsync(id.Value);
            if (opportunity == null) return NotFound();
            if (!CanManageOpportunityType(opportunity.Type)) return GetRole() == null ? RedirectToPickUser() : StatusCode(403);

            await PopulateDropDownsAsync(opportunity);
            SetRoleViewData();
            return View(opportunity);
        }

        // POST: Opportunities/Edit/5
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> Edit(int id, string? status, string? description, int? capacity, DateOnly? appCloseDate)
        {
            var existing = await LoadOpportunityDetailsAsync(id);
            if (existing == null) return NotFound();
            if (!CanManageOpportunityType(existing.Type)) return GetRole() == null ? RedirectToPickUser() : StatusCode(403);

            if (!string.IsNullOrWhiteSpace(status))
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.UpdateOpportunityStatus @opp_id={id}, @status={status}");
            }

            if (existing.Type == "Thesis")
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.UpdateThesisTopic @opp_id={id}, @description={description}, @capacity={capacity}, @app_close_date={appCloseDate}");
                TempData["StatusMessage"] = "Thesis topic updated.";
            }
            else
            {
                TempData["StatusMessage"] = "Opportunity status updated.";
            }

            return RedirectToAction(nameof(Index));
        }

        // GET: Opportunities/AddEligibleProgram/5
        public async Task<IActionResult> AddEligibleProgram(int? id)
        {
            if (!IsCoordinator()) return GetRole() == null ? RedirectToPickUser() : StatusCode(403);
            if (id == null) return NotFound();
            var opportunity = await LoadOpportunityDetailsAsync(id.Value);
            if (opportunity == null) return NotFound();
 

            ViewBag.Opportunity = opportunity;
            ViewBag.OppId = id.Value;
            ViewBag.Programs = new SelectList(await _context.Programs.AsNoTracking().ToListAsync(), "ProgramId", "Name");
            return View();
        }

        // POST: Opportunities/AddEligibleProgram
        [HttpPost]
        [ValidateAntiForgeryToken]
        public async Task<IActionResult> AddEligibleProgram(int oppId, int programId)
        {
            if (!IsCoordinator()) return GetRole() == null ? RedirectToPickUser() : StatusCode(403);

            var existing = await LoadOpportunityDetailsAsync(oppId);
            if (existing == null) return NotFound();
 

            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync(
                    $"EXEC dbo.AddEligibleProgram @opp_id={oppId}, @program_id={programId}");
                TempData["StatusMessage"] = "Eligible program added successfully.";
                return RedirectToAction(nameof(Details), new { id = oppId });
            }
            catch (SqlException ex)
            {
                TempData["ErrorMessage"] = ex.Number is 2627 or 2601
                    ? "This program is already eligible for this opportunity. Choose a different program."
                    : "Could not add the eligible program. Check that the opportunity and program still exist, then try again.";
                return RedirectToAction(nameof(AddEligibleProgram), new { id = oppId });
            }
        }
    }
}
