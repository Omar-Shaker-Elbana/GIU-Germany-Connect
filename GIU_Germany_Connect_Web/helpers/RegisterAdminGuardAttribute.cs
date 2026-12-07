using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Helpers;

// Allows the action only if the caller is an Admin, or if no System Admin exists yet (first-time setup).
public class RegisterAdminGuardAttribute : ActionFilterAttribute
{
    public override async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
    {
        var http = context.HttpContext;

        if (http.Session.GetString(DevSession.Role) == DevSession.RoleAdmin)
        {
            await next();
            return;
        }

        var db = http.RequestServices.GetRequiredService<GIUGermanyConnectContext>();
        var adminCount = await db.Database
            .SqlQuery<int>($"SELECT COUNT(*) AS Value FROM dbo.System_Admin")
            .SingleAsync();

        if (adminCount == 0)
        {
            await next();
            return;
        }

        if (http.Session.GetInt32(DevSession.PersonId) == null)
        {
            context.Result = new RedirectToActionResult("Login", "Account",
                new { returnUrl = http.Request.Path + http.Request.QueryString });
        }
        else
        {
            context.Result = new StatusCodeResult(StatusCodes.Status403Forbidden);
        }
    }
}