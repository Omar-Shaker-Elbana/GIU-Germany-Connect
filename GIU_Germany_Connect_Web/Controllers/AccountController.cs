using System.Data;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class AccountController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public AccountController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    [HttpGet]
    public IActionResult Login(string? returnUrl = null)
    {
        ViewBag.ReturnUrl = returnUrl;
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Login(string email, string password, string? returnUrl = null)
    {
        if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(password))
        {
            ViewBag.Error = "Email and password are required.";
            ViewBag.ReturnUrl = returnUrl;
            return View();
        }

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.UserLogin";
            cmd.CommandType = CommandType.StoredProcedure;

            var pEmail = cmd.CreateParameter();
            pEmail.ParameterName = "@email";
            pEmail.Value = email;
            cmd.Parameters.Add(pEmail);

            var pPass = cmd.CreateParameter();
            pPass.ParameterName = "@password";
            pPass.Value = password;
            cmd.Parameters.Add(pPass);

            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var success = !reader.IsDBNull(reader.GetOrdinal("Success")) && Convert.ToBoolean(reader["Success"]);
                var message = reader["Message"]?.ToString() ?? "Login failed.";

                if (!success)
                {
                    ViewBag.Error = message;
                    ViewBag.ReturnUrl = returnUrl;
                    return View();
                }

                var personId = Convert.ToInt32(reader["PersonId"]);
                var fullName = reader["FullName"]?.ToString() ?? "";
                var role = reader["Role"]?.ToString() ?? "User";
                var profilePicture = reader["ProfilePicture"] == DBNull.Value ? null : reader["ProfilePicture"]?.ToString();

                HttpContext.Session.SetInt32(DevSession.PersonId, personId);
                HttpContext.Session.SetString(DevSession.Role, role);
                HttpContext.Session.SetString(DevSession.DisplayName, fullName);
                if (!string.IsNullOrWhiteSpace(profilePicture))
                    HttpContext.Session.SetString(DevSession.ProfilePicture, profilePicture);
                else
                    HttpContext.Session.Remove(DevSession.ProfilePicture);

                if (!string.IsNullOrWhiteSpace(returnUrl) && Url.IsLocalUrl(returnUrl))
                    return Redirect(returnUrl);

                return RedirectToAction("Index", "Home");
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.Error = "Login failed. Please try again.";
        ViewBag.ReturnUrl = returnUrl;
        return View();
    }

    [HttpGet]
    [RegisterAdminGuard]
    public IActionResult RegisterAdmin()
    {
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    [RegisterAdminGuard]
    public async Task<IActionResult> RegisterAdmin(string fullName, string email, string? phone, string password)
    {
        if (string.IsNullOrWhiteSpace(fullName) || string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(password))
        {
            ViewBag.Error = "Full name, email, and password are required.";
            return View();
        }

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.RegisterSystemAdmin";
            cmd.CommandType = CommandType.StoredProcedure;

            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone", (object?)phone ?? DBNull.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", password));

            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var success = Convert.ToBoolean(reader["Success"]);
                var message = reader["Message"]?.ToString() ?? "";
                if (success)
                {
                    TempData["StatusMessage"] = message + " You can now log in.";
                    return RedirectToAction(nameof(Login));
                }
                ViewBag.Error = message;
                return View();
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.Error = "Registration failed.";
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult Logout()
    {
        HttpContext.Session.Clear();
        return RedirectToAction("Index", "Home");
    }

    [HttpGet]
    public async Task<IActionResult> Profile()
    {
        var personId = HttpContext.Session.GetInt32(DevSession.PersonId);
        if (personId == null) return RedirectToAction(nameof(Login));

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
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }

        ViewBag.ProfilePicture = HttpContext.Session.GetString(DevSession.ProfilePicture);
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Profile(string profilePictureUrl)
    {
        var personId = HttpContext.Session.GetInt32(DevSession.PersonId);
        if (personId == null) return RedirectToAction(nameof(Login));

        if (string.IsNullOrWhiteSpace(profilePictureUrl))
        {
            TempData["ErrorMessage"] = "Please provide a profile picture URL/path.";
            return RedirectToAction(nameof(Profile));
        }

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.UpdateProfilePicture";
            cmd.CommandType = CommandType.StoredProcedure;
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@person_id", personId.Value));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@profile_picture", profilePictureUrl));
            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var success = Convert.ToBoolean(reader["Success"]);
                var message = reader["Message"]?.ToString() ?? "";
                if (success)
                {
                    HttpContext.Session.SetString(DevSession.ProfilePicture, profilePictureUrl);
                    TempData["StatusMessage"] = message;
                }
                else
                {
                    TempData["ErrorMessage"] = message;
                }
            }
        }
        finally
        {
            await _context.Database.CloseConnectionAsync();
        }
        return RedirectToAction(nameof(Profile));
    }

    [HttpGet]
    public IActionResult ProfilePicture() => RedirectToAction(nameof(Profile));
}
