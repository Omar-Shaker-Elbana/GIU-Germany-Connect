using System.ComponentModel.DataAnnotations;
using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// System Admin: platform statistics, extra roles (topic provider / interviewer) and contact details.
public class AdminToolsController : PortalController
{
    // A person may become a topic provider or interviewer only if they are a GIU academic,
    // a partner professor or a company representative.
    private const string Eligible =
        "(EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = P.person_id) " +
        "OR EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = P.person_id) " +
        "OR EXISTS (SELECT 1 FROM Company_Rep WHERE person_id = P.person_id))";

    public AdminToolsController(GIUGermanyConnectContext context, ILogger<AdminToolsController> logger)
        : base(context, logger) { }

    // GET: /AdminTools/Stats
    public async Task<IActionResult> Stats()
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        ViewBag.Stats = await Db.QueryAsync(Context_,
            "SELECT Role, NumberOfPersons, ActiveAccounts FROM dbo.GetUserStatsByRole() ORDER BY NumberOfPersons DESC, Role");
        ViewBag.Admins = await Db.ScalarAsync<int>(Context_, "SELECT COUNT(*) FROM System_Admin");
        ViewBag.People = await Db.ScalarAsync<int>(Context_, "SELECT COUNT(*) FROM Person");
        return View();
    }

    // GET: /AdminTools/Roles
    public async Task<IActionResult> Roles()
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        ViewBag.ProviderCandidates = await Options(
            "SELECT P.person_id, P.full_name + ' (' + P.email + ')' FROM Person P " +
            "WHERE P.account_status = 'Active' AND " + Eligible +
            " AND NOT EXISTS (SELECT 1 FROM Topic_Provider T WHERE T.person_id = P.person_id) ORDER BY P.full_name");
        ViewBag.InterviewerCandidates = await Options(
            "SELECT P.person_id, P.full_name + ' (' + P.email + ')' FROM Person P " +
            "WHERE P.account_status = 'Active' AND " + Eligible +
            " AND NOT EXISTS (SELECT 1 FROM Interviewer I WHERE I.person_id = P.person_id) ORDER BY P.full_name");
        ViewBag.Providers = await Db.QueryAsync(Context_,
            "SELECT P.full_name AS Name, P.email AS Email FROM Topic_Provider T JOIN Person P ON P.person_id = T.person_id ORDER BY P.full_name");
        ViewBag.Interviewers = await Db.QueryAsync(Context_,
            "SELECT P.full_name AS Name, P.email AS Email, I.role AS Role FROM Interviewer I JOIN Person P ON P.person_id = I.person_id ORDER BY P.full_name");
        return View();
    }

    // POST: /AdminTools/AddTopicProvider
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddTopicProvider(int personId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Person P WHERE P.person_id = @id AND P.account_status = 'Active' AND " + Eligible, ("id", personId)))
            return Back(nameof(Roles), null, false, "Choose an active GIU academic, partner professor or company representative.");
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Topic_Provider WHERE person_id = @id", ("id", personId)))
            return Back(nameof(Roles), null, false, "This person can already submit thesis topics.");

        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.RegisterTopicProvider", ("person_id", personId)),
            "The person can now submit thesis topics.");
        return RedirectToAction(nameof(Roles));
    }

    // POST: /AdminTools/AddInterviewer
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddInterviewer(int personId, string? role)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        var problem = await CheckTextAsync(("Interviewer role", role, 50, true));
        if (problem != null) return Back(nameof(Roles), null, false, problem);
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Person P WHERE P.person_id = @id AND P.account_status = 'Active' AND " + Eligible, ("id", personId)))
            return Back(nameof(Roles), null, false, "Choose an active GIU academic, partner professor or company representative.");
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Interviewer WHERE person_id = @id", ("id", personId)))
            return Back(nameof(Roles), null, false, "This person is already registered as an interviewer.");

        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.RegisterInterviewer", ("person_id", personId), ("role", role!.Trim())),
            "The person is now registered as an interviewer.");
        return RedirectToAction(nameof(Roles));
    }

    // GET: /AdminTools/Contact
    public async Task<IActionResult> Contact(int? personId)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        ViewBag.People = await Options("SELECT person_id, full_name + ' (' + email + ')' FROM Person ORDER BY full_name");
        ViewBag.PersonId = personId;
        if (personId.HasValue)
        {
            var row = await Db.QueryAsync(Context_, "SELECT full_name, email, phone FROM Person WHERE person_id = @id", ("id", personId.Value));
            if (!row.IsEmpty)
            {
                ViewBag.FullName = row.Text(row.Rows[0], "full_name");
                ViewBag.Email = row.Text(row.Rows[0], "email");
                ViewBag.Phone = row.Text(row.Rows[0], "phone");
            }
        }
        return View();
    }

    // POST: /AdminTools/Contact
    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Contact(int personId, string? email, string? phone)
    {
        if (Gate(DevSession.RoleAdmin) is { } denied) return denied;
        var route = new { personId };
        email = Clean(email);
        phone = Clean(phone);
        var problem = await CheckTextAsync(("Email", email, 150, true), ("Phone", phone, 30, false));
        if (problem != null) return Back(nameof(Contact), route, false, problem);
        if (!new EmailAddressAttribute().IsValid(email))
            return Back(nameof(Contact), route, false, "Enter a valid email address, for example name@giu-uni.de.");
        if (!await Db.ExistsAsync(Context_, "SELECT 1 FROM Person WHERE person_id = @id", ("id", personId)))
            return Back(nameof(Contact), null, false, "Choose a person.");
        if (await Db.ExistsAsync(Context_, "SELECT 1 FROM Person WHERE email = @e AND person_id <> @id", ("e", email), ("id", personId)))
            return Back(nameof(Contact), route, false, "Another account already uses this email address.");

        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.UpdatePersonContact",
                ("person_id", personId), ("email", email), ("phone", phone)),
            "Contact details updated.",
            duplicateMessage: "Another account already uses this email address.");
        return RedirectToAction(nameof(Contact), route);
    }
}
