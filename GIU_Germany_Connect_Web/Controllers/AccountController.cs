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

        var clientIp = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";
        if (LoginThrottle.IsLockedOut(clientIp, email, out var retryAfter))
        {
            var minutes = Math.Max(1, (int)Math.Ceiling(retryAfter.TotalMinutes));
            Response.StatusCode = StatusCodes.Status429TooManyRequests;
            Response.Headers["Retry-After"] = ((int)Math.Ceiling(retryAfter.TotalSeconds)).ToString();
            ViewBag.Error = $"Too many failed sign-in attempts. Please try again in {minutes} minute(s).";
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
                    LoginThrottle.RecordFailure(clientIp, email);
                    ViewBag.Error = message;
                    ViewBag.ReturnUrl = returnUrl;
                    return View();
                }

                LoginThrottle.Reset(clientIp, email);

                var personId = Convert.ToInt32(reader["PersonId"]);
                var fullName = reader["FullName"]?.ToString() ?? "";
                var role = reader["Role"]?.ToString() ?? "User";
                var profilePicture = reader["ProfilePicture"] == DBNull.Value ? null : reader["ProfilePicture"]?.ToString();

                // Drop anything left in the pre-login session before the new identity is stored.
                HttpContext.Session.Clear();

                HttpContext.Session.SetInt32(DevSession.PersonId, personId);
                HttpContext.Session.SetString(DevSession.Role, role);
                HttpContext.Session.SetString(DevSession.DisplayName, fullName);
                if (!string.IsNullOrWhiteSpace(profilePicture))
                    HttpContext.Session.SetString(DevSession.ProfilePicture, profilePicture);
                else
                    HttpContext.Session.Remove(DevSession.ProfilePicture);

                // Never follow a returnUrl into the Admin area unless the user is an admin.
                if (!string.IsNullOrWhiteSpace(returnUrl) && Url.IsLocalUrl(returnUrl)
                    && !(returnUrl.StartsWith("/Admin", StringComparison.OrdinalIgnoreCase)
                         && role != DevSession.RoleAdmin))
                    return Redirect(returnUrl);

                // Students land on their own start page.
                if (role == DevSession.RoleStudent)
                    return RedirectToAction("Index", "StudentProfile");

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

        // Same rules as the Add* admin forms: length limits, email format, Latin-only text.
        PersonFieldValidator.Validate(ModelState, fullName, email, phone, password);

        if (ModelState.IsValid)
        {
            var unsupported = await SqlTextValidator.FindUnsupportedFieldsAsync(_context,
                ("Full name", fullName), ("Email", email), ("Phone", phone));
            SqlTextValidator.AddErrors(ModelState, unsupported);
        }

        if (!ModelState.IsValid)
        {
            ViewBag.Error = ModelState.Values
                .SelectMany(v => v.Errors)
                .Select(e => e.ErrorMessage)
                .FirstOrDefault(m => !string.IsNullOrWhiteSpace(m)) ?? "Please check the details and try again.";
            return View();
        }

        var conn = _context.Database.GetDbConnection();
        await _context.Database.OpenConnectionAsync();
        try
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dbo.RegisterSystemAdmin";
            cmd.CommandType = CommandType.StoredProcedure;

            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@full_name", fullName.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@email", email.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@phone",
                string.IsNullOrWhiteSpace(phone) ? DBNull.Value : phone.Trim()));
            cmd.Parameters.Add(new Microsoft.Data.SqlClient.SqlParameter("@password", password));

            using var reader = await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
            {
                var success = Convert.ToBoolean(reader["Success"]);
                var message = reader["Message"]?.ToString() ?? "";
                if (success)
                {
                    if (HttpContext.Session.GetString(DevSession.Role) == DevSession.RoleAdmin)
                    {
                        TempData["StatusMessage"] = message;
                        return RedirectToAction("Index", "Admin");
                    }

                    TempData["StatusMessage"] = message + " You can now log in.";
                    return RedirectToAction(nameof(Login));
                }
                ViewBag.Error = message;
                return View();
            }
        }
        catch (Exception)
        {
            // Do not expose raw database exception details to the user.
            ViewBag.Error = "The account could not be created. Please check the details and try again.";
            return View();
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
    public IActionResult SwitchRole(string role)
    {
        if (HttpContext.Items["AccountRoles"] is not List<string> roles || !roles.Contains(role))
            return Unauthorized();

        HttpContext.Session.SetString(DevSession.Role, role);
        return RedirectToAction("Index", "Home");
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
    [RequestSizeLimit(3 * 1024 * 1024)]
    public async Task<IActionResult> Profile(string? profilePictureUrl, IFormFile? pictureFile)
    {
        var personId = HttpContext.Session.GetInt32(DevSession.PersonId);
        if (personId == null) return RedirectToAction(nameof(Login));

        string? uploadedPath = null;
        if (pictureFile != null)
        {
            if (pictureFile.Length < 12 || pictureFile.Length > 2 * 1024 * 1024)
            {
                TempData["ErrorMessage"] = "Choose a PNG or JPEG image up to 2 MB.";
                return RedirectToAction(nameof(Profile));
            }

            await using var input = pictureFile.OpenReadStream();
            var header = new byte[8];
            await input.ReadExactlyAsync(header);
            var png = header.SequenceEqual(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 });
            var jpeg = header[0] == 255 && header[1] == 216 && header[2] == 255;
            if (!png && !jpeg)
            {
                TempData["ErrorMessage"] = "Unsupported file. Choose a PNG or JPEG image.";
                return RedirectToAction(nameof(Profile));
            }

            var name = Guid.NewGuid().ToString("N") + (png ? ".png" : ".jpg");
            Directory.CreateDirectory(PictureDirectory);
            uploadedPath = Path.Combine(PictureDirectory, name);
            input.Position = 0;
            await using var output = System.IO.File.Create(uploadedPath);
            await input.CopyToAsync(output);
            profilePictureUrl = "/Account/Avatar/" + name;
        }
        else if (profilePictureUrl?.Length > 500 ||
            (!string.IsNullOrWhiteSpace(profilePictureUrl) && !Url.IsLocalUrl(profilePictureUrl) &&
            (!Uri.TryCreate(profilePictureUrl, UriKind.Absolute, out var uri) || uri.Scheme != "https")))
        {
            TempData["ErrorMessage"] = "Choose an image or enter a valid https:// image URL.";
            return RedirectToAction(nameof(Profile));
        }

        if (string.IsNullOrWhiteSpace(profilePictureUrl))
        {
            TempData["ErrorMessage"] = "Please provide a profile picture URL/path.";
            return RedirectToAction(nameof(Profile));
        }

        // Remember the current picture so a replaced upload can be removed from disk afterwards.
        var previousPicture = await _context.People
            .AsNoTracking()
            .Where(p => p.PersonId == personId.Value)
            .Select(p => p.ProfilePicture)
            .FirstOrDefaultAsync();

        var conn = _context.Database.GetDbConnection();
        try
        {
            await _context.Database.OpenConnectionAsync();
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
                    uploadedPath = null;
                    DeleteReplacedAvatar(previousPicture, profilePictureUrl);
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
            if (uploadedPath != null) System.IO.File.Delete(uploadedPath);
            await _context.Database.CloseConnectionAsync();
        }
        return RedirectToAction(nameof(Profile));
    }

    private static string PictureDirectory => Path.Combine(Directory.GetCurrentDirectory(), "App_Data", "avatars");

    // Deletes the previously uploaded avatar file once a different picture has been saved.
    private static void DeleteReplacedAvatar(string? previousPicture, string newPicture)
    {
        if (string.IsNullOrWhiteSpace(previousPicture) || previousPicture == newPicture) return;

        var match = System.Text.RegularExpressions.Regex.Match(previousPicture, @"^/Account/Avatar/([a-f0-9]{32}[.](png|jpg))$");
        if (!match.Success) return;

        try
        {
            var path = Path.Combine(PictureDirectory, match.Groups[1].Value);
            if (System.IO.File.Exists(path)) System.IO.File.Delete(path);
        }
        catch (IOException)
        {
            // The old file is only clutter; failing to delete it must not fail the profile update.
        }
        catch (UnauthorizedAccessException)
        {
        }
    }

    [HttpGet]
    public IActionResult Avatar(string id)
    {
        if (HttpContext.Session.GetInt32(DevSession.PersonId) == null) return Unauthorized();
        if (id == null || !System.Text.RegularExpressions.Regex.IsMatch(id, @"^[a-f0-9]{32}[.](png|jpg)$"))
            return NotFound();
        var path = Path.Combine(PictureDirectory, id);
        if (!System.IO.File.Exists(path)) return NotFound();
        Response.Headers["X-Content-Type-Options"] = "nosniff";
        return PhysicalFile(path, id.EndsWith(".png") ? "image/png" : "image/jpeg");
    }

    [HttpGet]
    public IActionResult ProfilePicture() => RedirectToAction(nameof(Profile));
}
