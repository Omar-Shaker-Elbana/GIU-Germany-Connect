using System.Data;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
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

    private IActionResult RequireAdmin()
    {
        if (IsAdmin()) return null!;
        if (HttpContext.Session.GetInt32(DevSession.PersonId) == null)
            return RedirectToAction("Login", "Account", new { returnUrl = Request.Path + Request.QueryString });
        return Forbid();
    }

    public IActionResult Index()
    {
        if (!IsAdmin()) return RequireAdmin();
        return View();
    }

    [HttpGet]
    public IActionResult AddStudent()
    {
        if (!IsAdmin()) return RequireAdmin();
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddStudent(string fullName, string email, string? phone, string? studentNo, int? currentSemester, decimal? gpa, string? languageLevel, string? cv, int? programId, string? password)
    {
        if (!IsAdmin()) return RequireAdmin();
        return await ExecPersonProc("dbo.AddStudent", async cmd =>
        {
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", (object?)phone ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@student_no", (object?)studentNo ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@current_semester", (object?)currentSemester ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@gpa", (object?)gpa ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@language_level", (object?)languageLevel ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@cv", (object?)cv ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@program_id", (object?)programId ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", (object?)password ?? DBNull.Value));
            await Task.CompletedTask;
        }, nameof(AddStudent));
    }

    [HttpGet]
    public IActionResult AddGiuAcademic()
    {
        if (!IsAdmin()) return RequireAdmin();
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddGiuAcademic(string fullName, string email, string? phone, string? academicRank, int? deptId, string? password)
    {
        if (!IsAdmin()) return RequireAdmin();
        return await ExecPersonProc("dbo.AddGIUAcademic", async cmd =>
        {
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", (object?)phone ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@academic_rank", (object?)academicRank ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@dept_id", (object?)deptId ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", (object?)password ?? DBNull.Value));
            await Task.CompletedTask;
        }, nameof(AddGiuAcademic));
    }

    [HttpGet]
    public IActionResult AddPartnerProfessor()
    {
        if (!IsAdmin()) return RequireAdmin();
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> AddPartnerProfessor(string fullName, string email, string? phone, string? title, int? pdeptId, string? password)
    {
        if (!IsAdmin()) return RequireAdmin();
        return await ExecPersonProc("dbo.AddPartnerProfessor", async cmd =>
        {
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", (object?)phone ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@title", (object?)title ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@pdept_id", (object?)pdeptId ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", (object?)password ?? DBNull.Value));
            await Task.CompletedTask;
        }, nameof(AddPartnerProfessor));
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
        return await ExecPersonProc("dbo.AddCompanyRep", async cmd =>
        {
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", (object?)phone ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@company_name", (object?)companyName ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@sector", (object?)sector ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@position", (object?)position ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@location", (object?)location ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", (object?)password ?? DBNull.Value));
            await Task.CompletedTask;
        }, nameof(AddCompanyRep));
    }

    private async Task<IActionResult> ExecPersonProc(string procName, Func<System.Data.Common.DbCommand, Task> addParams, string viewName)
    {
        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = procName;
            cmd.CommandType = CommandType.StoredProcedure;
            await addParams(cmd);
            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var success = !reader.IsDBNull(reader.GetOrdinal("Success")) && Convert.ToBoolean(reader["Success"]);
                var message = reader["Message"]?.ToString() ?? "";
                if (success) { TempData["StatusMessage"] = message; return RedirectToAction(nameof(Index)); }
                ViewBag.Error = message;
                return View(viewName);
            }
        }
        catch (Exception ex)
        {
            ViewBag.Error = ex.GetBaseException().Message;
            return View(viewName);
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }
        ViewBag.Error = "Operation failed.";
        return View(viewName);
    }

    [HttpGet]
    public async Task<IActionResult> ViewPerson(int? personId)
    {
        if (!IsAdmin()) return RequireAdmin();
        if (personId == null) return View(null);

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
            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var dict = new Dictionary<string, object?>();
                for (int i = 0; i < reader.FieldCount; i++)
                    dict[reader.GetName(i)] = reader.IsDBNull(i) ? null : reader.GetValue(i);
                ViewBag.PersonInfo = dict;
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
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        return RedirectToAction(nameof(ViewPerson), new { personId });
    }
}
