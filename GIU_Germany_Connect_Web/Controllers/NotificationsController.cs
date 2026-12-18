using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Data.SqlClient;

namespace GIU_Germany_Connect_Web.Controllers;

public class NotificationsController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public NotificationsController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    private int? PersonId => HttpContext.Session.GetInt32(DevSession.PersonId);
    private bool IsAdmin => PersonId != null && HttpContext.Session.GetString(DevSession.Role) == DevSession.RoleAdmin;

    public async Task<IActionResult> Index(bool unread = false)
    {
        if (PersonId == null) return RedirectToAction("Login", "Account");
        ViewBag.Unread = unread;
        var messages = await _context.Notifications.FromSqlInterpolated($@"SELECT *, {PersonId} AS recipient_id
            FROM dbo.ViewMyNotifications({PersonId}, {unread}) ORDER BY [timestamp] DESC, notif_id DESC")
            .AsNoTracking().ToListAsync();
        return View(messages);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Read(int id, bool unread)
    {
        if (PersonId == null) return Unauthorized();
        var changed = await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.MarkNotificationRead {id}, {PersonId}");
        if (changed > 0) TempData["StatusMessage"] = "Notification marked as read.";
        else TempData["ErrorMessage"] = "Notification unavailable. Refresh your inbox.";
        return RedirectToAction(nameof(Index), new { unread });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> ReadAll(bool unread)
    {
        if (PersonId == null) return Unauthorized();
        await _context.Database.ExecuteSqlInterpolatedAsync($"EXEC dbo.MarkAllNotificationsRead {PersonId}");
        TempData["StatusMessage"] = "All notifications marked as read.";
        return RedirectToAction(nameof(Index), new { unread });
    }

    private async Task LoadRecipients()
    {
        ViewBag.Recipients = await _context.People.OrderBy(p => p.FullName)
            .Select(p => new Microsoft.AspNetCore.Mvc.Rendering.SelectListItem(p.FullName + " (" + p.Email + ")", p.PersonId.ToString()))
            .ToListAsync();
    }

    public async Task<IActionResult> Send()
    {
        if (!IsAdmin) return Unauthorized();
        await LoadRecipients();
        return View(new Notification { Category = "General", Urgency = "Medium" });
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Send([Bind("RecipientId,Message,Category,Urgency")] Notification model)
    {
        if (!IsAdmin) return Unauthorized();
        if (!await _context.People.AnyAsync(p => p.PersonId == model.RecipientId))
            ModelState.AddModelError(nameof(model.RecipientId), "Choose a recipient.");
        if (string.IsNullOrWhiteSpace(model.Message) || model.Message.Length > 500)
            ModelState.AddModelError(nameof(model.Message), "Enter a message of up to 500 characters.");
        if (string.IsNullOrWhiteSpace(model.Category) || model.Category.Length > 30)
            ModelState.AddModelError(nameof(model.Category), "Enter a category of up to 30 characters.");
        if (model.Urgency is not ("Low" or "Medium" or "High"))
            ModelState.AddModelError(nameof(model.Urgency), "Choose an urgency level.");
        if (ModelState.IsValid)
        {
            try
            {
                await _context.Database.ExecuteSqlInterpolatedAsync($@"EXEC dbo.SendNotification
                    {model.RecipientId}, {model.Message}, {model.Category}, {model.Urgency}");
                TempData["StatusMessage"] = "Notification sent.";
                return RedirectToAction(nameof(Index));
            }
            catch (SqlException)
            {
                ModelState.AddModelError("", "Could not send the message. Check the recipient and retry.");
            }
        }
        await LoadRecipients();
        return View(model);
    }
}
