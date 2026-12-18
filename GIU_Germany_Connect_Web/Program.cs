
using GIU_Germany_Connect_Web.Models;
using GIU_Germany_Connect_Web.Data;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddControllersWithViews();
builder.Services.AddDistributedMemoryCache();
builder.Services.AddSession(options =>
{
    options.IdleTimeout = TimeSpan.FromHours(2);
    options.Cookie.HttpOnly = true;
    options.Cookie.IsEssential = true;
});

// Register database context.
builder.Services.AddDbContext<GIUGermanyConnectContext>(options =>
    options.UseSqlServer(
        builder.Configuration.GetConnectionString("DefaultConnection")));

var app = builder.Build();

// Configure the HTTP request pipeline.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseRouting();
app.UseSession();

app.Use(async (context, next) =>
{
    var session = context.Session;
    var id = session.GetInt32(DevSession.PersonId);
    if (id.HasValue && context.GetEndpoint()?.Metadata.GetMetadata<Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor>() != null)
    {
        var db = context.RequestServices.GetRequiredService<GIUGermanyConnectContext>();
        var roles = await AccountRoles.GetAsync(db, id.Value);
        if (!roles.Contains(session.GetString(DevSession.Role) ?? ""))
        {
            session.Clear();
            context.Response.Redirect("/Account/Login?expired=true");
            return;
        }
        context.Items["AccountRoles"] = roles;
        try
        {
            context.Items["UnreadCount"] = await GIU_Germany_Connect_Web.Helpers.Db.ScalarAsync<int>(db,
                "SELECT dbo.GetUnreadCount(@id)", ("id", id.Value));
        }
        catch (System.Data.Common.DbException)
        {
            // The badge is a convenience; never let it break a page.
            context.Items["UnreadCount"] = 0;
        }
        if (session.GetString(DevSession.Role) == DevSession.RoleCoordinator)
        {
            context.Items["CooperationCoordinator"] = await db.People.AnyAsync(p => p.PersonId == id &&
                p.GiuAcademic != null && (p.GiuAcademic.CooperationAgreements.Any() || p.GiuAcademic.ProfessorVisits.Any()));
        }
    }
    await next();
});

app.UseAuthorization();

app.MapStaticAssets();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}")
    .WithStaticAssets();

app.Run();
