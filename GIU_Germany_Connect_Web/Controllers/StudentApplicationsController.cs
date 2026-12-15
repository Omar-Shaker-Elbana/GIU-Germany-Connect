using System.Data;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class StudentApplicationsController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public StudentApplicationsController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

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

    private static DateOnly GetDateOnly(IDataRecord reader, string column)
    {
        var value = reader[column];
        if (value is DateOnly d) return d;
        return DateOnly.FromDateTime((DateTime)value);
    }

    private async Task<List<Opportunity>> QueryOpportunitiesFromBrowseAsync(string? type)
    {
        var list = new List<Opportunity>();
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "SELECT opp_id, title, type, status, app_open_date, app_close_date, remaining_capacity, location_mode FROM dbo.BrowseOpenOpportunities('__ALL__') ORDER BY app_open_date DESC, title";

            using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                list.Add(new Opportunity
                {
                    OppId = Convert.ToInt32(reader["opp_id"]),
                    Title = reader["title"]?.ToString() ?? string.Empty,
                    Type = reader["type"] == DBNull.Value ? null : reader["type"]?.ToString(),
                    Status = reader["status"]?.ToString() ?? "Open",
                    AppOpenDate = GetDateOnly(reader, "app_open_date"),
                    AppCloseDate = GetDateOnly(reader, "app_close_date"),
                    Capacity = reader["remaining_capacity"] == DBNull.Value ? null : Convert.ToInt32(reader["remaining_capacity"]),
                    LocationMode = reader["location_mode"] == DBNull.Value ? null : reader["location_mode"]?.ToString()
                });
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        // '__ALL__' ignores the type argument, so filter by type here.
        if (!string.IsNullOrWhiteSpace(type))
            list = list.Where(o => string.Equals(o.Type, type, StringComparison.OrdinalIgnoreCase)).ToList();
        return list;
    }

    private static DateOnly? GetNullableDateOnly(IDataRecord reader, string column)
    {
        var value = reader[column];
        if (value == DBNull.Value) return null;
        if (value is DateOnly d) return d;
        return DateOnly.FromDateTime((DateTime)value);
    }

    private static DateTime? GetNullableDateTime(IDataRecord reader, string column)
    {
        var value = reader[column];
        if (value == DBNull.Value) return null;
        return (DateTime)value;
    }

    private static string? GetNullableString(IDataRecord reader, string column)
    {
        var value = reader[column];
        return value == DBNull.Value ? null : value.ToString();
    }

    private static int? GetNullableInt(IDataRecord reader, string column)
    {
        var value = reader[column];
        return value == DBNull.Value ? null : Convert.ToInt32(value);
    }

    private async Task<List<string>> GetOpenOpportunityTypesAsync()
    {
        var rows = await QueryOpportunitiesFromBrowseAsync(null);
        return rows
            .Where(r => !string.IsNullOrWhiteSpace(r.Type))
            .Select(r => r.Type!)
            .Distinct()
            .OrderBy(t => t)
            .ToList();
    }

    // GET: /StudentApplications?type=Thesis
    public async Task<IActionResult> Index(string? type)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        ViewBag.Types = await GetOpenOpportunityTypesAsync();
        ViewBag.SelectedType = type;

        var selectedType = string.IsNullOrWhiteSpace(type) ? null : type;
        var opportunities = await QueryOpportunitiesFromBrowseAsync(selectedType);
        return View(opportunities);
    }

    // GET: /StudentApplications/Eligible
    public async Task<IActionResult> Eligible()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var opportunities = await _context.Opportunities
            .FromSqlInterpolated($"SELECT * FROM dbo.ViewEligibleOpportunities({studentId.Value})")
            .AsNoTracking()
            .ToListAsync();

        return View(opportunities);
    }

    // GET: /StudentApplications/Details/5
    public async Task<IActionResult> Details(int? id)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();
        if (id == null) return NotFound();

        Opportunity? opportunity = null;
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "SELECT * FROM dbo.ViewOpportunityDetails(@opp_id)";
            var p = cmd.CreateParameter();
            p.ParameterName = "@opp_id";
            p.Value = id.Value;
            cmd.Parameters.Add(p);

            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                opportunity = new Opportunity
                {
                    OppId = Convert.ToInt32(reader["opp_id"]),
                    Title = reader["title"].ToString() ?? string.Empty,
                    Description = GetNullableString(reader, "description"),
                    Type = GetNullableString(reader, "type"),
                    Status = reader["status"].ToString() ?? string.Empty,
                    AppOpenDate = GetDateOnly(reader, "app_open_date"),
                    AppCloseDate = GetDateOnly(reader, "app_close_date"),
                    Capacity = GetNullableInt(reader, "capacity"),
                    LocationMode = GetNullableString(reader, "location_mode"),
                    AgreementId = GetNullableInt(reader, "agreement_id"),
                    OfferedByRepId = GetNullableInt(reader, "offered_by_rep_id")
                };

                // Requirement/subtype details come from the same M2 function result.
                ViewBag.FieldName = GetNullableString(reader, "field_name");
                ViewBag.ProgramName = GetNullableString(reader, "program_name");
                ViewBag.PrerequisiteCourse = GetNullableString(reader, "prerequisite_course");
                ViewBag.SkillName = GetNullableString(reader, "skill_name");
                ViewBag.LanguageReq = GetNullableString(reader, "language_req");

                ViewBag.ShortDuration = GetNullableString(reader, "short_duration");
                ViewBag.ShortLocation = GetNullableString(reader, "short_location");
                ViewBag.HostingArrangements = GetNullableString(reader, "hosting_arrangements");
                ViewBag.ShortHostUniId = GetNullableInt(reader, "short_host_uni_id");

                ViewBag.MobilityType = GetNullableString(reader, "mobility_type");
                ViewBag.MobilityDuration = GetNullableString(reader, "mobility_duration");
                ViewBag.SendingUniId = GetNullableInt(reader, "sending_uni_id");
                ViewBag.MobilityHostUniId = GetNullableInt(reader, "mobility_host_uni_id");

                ViewBag.ExpectedOutcomes = GetNullableString(reader, "expected_outcomes");
                ViewBag.FundingInfo = GetNullableString(reader, "funding_info");
                ViewBag.TravelInfo = GetNullableString(reader, "travel_info");
                ViewBag.AccommodationInfo = GetNullableString(reader, "accommodation_info");
                ViewBag.ProviderId = GetNullableInt(reader, "provider_id");
                ViewBag.SupervisorId = GetNullableInt(reader, "supervisor_id");
                ViewBag.CoSupervisorId = GetNullableInt(reader, "co_supervisor_id");
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        if (opportunity == null) return NotFound();
        bool alreadyApplied = false;
        var conn2 = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn2.CreateCommand();
            cmd.CommandText = "SELECT opp_id FROM dbo.ViewMyApplications(@student_id)";
            var p = cmd.CreateParameter();
            p.ParameterName = "@student_id";
            p.Value = studentId.Value;
            cmd.Parameters.Add(p);
            using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                if (!reader.IsDBNull(0) && Convert.ToInt32(reader[0]) == id.Value)
                {
                    alreadyApplied = true;
                    break;
                }
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.AlreadyApplied = alreadyApplied;
        return View(opportunity);
    }

    // POST: /StudentApplications/Apply
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Apply(int oppId, string? info)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        string message = "Could not submit the application. Please try again.";
        bool success = false;

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.SubmitApplication";
            cmd.CommandType = CommandType.StoredProcedure;

            var pStudent = cmd.CreateParameter();
            pStudent.ParameterName = "@student_id";
            pStudent.Value = studentId.Value;
            cmd.Parameters.Add(pStudent);

            var pOpp = cmd.CreateParameter();
            pOpp.ParameterName = "@opp_id";
            pOpp.Value = oppId;
            cmd.Parameters.Add(pOpp);

            var pInfo = cmd.CreateParameter();
            pInfo.ParameterName = "@info";
            pInfo.Value = (object?)info ?? DBNull.Value;
            cmd.Parameters.Add(pInfo);

            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                success = !reader.IsDBNull(reader.GetOrdinal("Success")) && Convert.ToBoolean(reader["Success"]);
                message = reader["Message"]?.ToString() ?? message;
            }
        }
        catch (SqlException ex) when (ex.Number is 2627 or 2601)
        {
            // Two submits raced (e.g. double click) and the UNIQUE(student_id, opp_id) key rejected the second.
            success = false;
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        if (success)
        {
            TempData["StatusMessage"] = message;
            return RedirectToAction(nameof(MyApplications));
        }

        // A repeated submit is not an error from the student's point of view: the application exists.
        // (Otherwise the first request succeeds and the second one's "already applied" overwrites the success.)
        if (await _context.Applications.AsNoTracking().AnyAsync(a => a.StudentId == studentId.Value && a.OppId == oppId))
        {
            TempData["StatusMessage"] = "Your application for this opportunity is submitted. You can track it below.";
            return RedirectToAction(nameof(MyApplications));
        }

        TempData["ErrorMessage"] = message;
        return RedirectToAction(nameof(Details), new { id = oppId });
    }

    // GET: /StudentApplications/MyApplications
    public async Task<IActionResult> MyApplications()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        var applications = new List<Application>();
        var nextInterviewByAppId = new Dictionary<int, DateTime?>();

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "SELECT * FROM dbo.ViewMyApplications(@student_id)";
            var p = cmd.CreateParameter();
            p.ParameterName = "@student_id";
            p.Value = studentId.Value;
            cmd.Parameters.Add(p);

            using var reader = await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
            {
                var appId = Convert.ToInt32(reader["app_id"]);
                var oppId = Convert.ToInt32(reader["opp_id"]);
                applications.Add(new Application
                {
                    AppId = appId,
                    StudentId = studentId.Value,
                    OppId = oppId,
                    AppDate = GetNullableDateOnly(reader, "app_date"),
                    Status = GetNullableString(reader, "status"),
                    DecisionDate = GetNullableDateOnly(reader, "decision_date"),
                    Opp = new Opportunity
                    {
                        OppId = oppId,
                        Title = reader["title"]?.ToString() ?? string.Empty,
                        Type = GetNullableString(reader, "type"),
                        Status = string.Empty,
                        AppOpenDate = default,
                        AppCloseDate = default
                    }
                });

                nextInterviewByAppId[appId] = GetNullableDateTime(reader, "next_interview");
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.NextInterviewByAppId = nextInterviewByAppId;
        return View(applications);
    }

    // POST: /StudentApplications/Withdraw
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Withdraw(int appId)
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return RedirectToPickUser();

        string message = "Could not withdraw the application. Please try again.";
        bool success = false;

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.WithdrawApplication";
            cmd.CommandType = CommandType.StoredProcedure;

            var pApp = cmd.CreateParameter();
            pApp.ParameterName = "@app_id";
            pApp.Value = appId;
            cmd.Parameters.Add(pApp);

            var pStudent = cmd.CreateParameter();
            pStudent.ParameterName = "@student_id";
            pStudent.Value = studentId.Value;
            cmd.Parameters.Add(pStudent);

            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                success = !reader.IsDBNull(reader.GetOrdinal("Success")) && Convert.ToBoolean(reader["Success"]);
                message = reader["Message"]?.ToString() ?? message;
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        if (success)
        {
            TempData["StatusMessage"] = message;
        }
        else if (await _context.Applications.AsNoTracking()
                     .AnyAsync(a => a.AppId == appId && a.StudentId == studentId.Value && a.Status == "Withdrawn"))
        {
            // Repeated submit (e.g. double click): the first request already withdrew it.
            TempData["StatusMessage"] = "Application withdrawn successfully.";
        }
        else
        {
            TempData["ErrorMessage"] = message;
        }

        return RedirectToAction(nameof(MyApplications));
    }
}
