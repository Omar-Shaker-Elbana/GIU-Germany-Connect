using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Controllers;

public class StudentParticipationsController : Controller
{
    private readonly GIUGermanyConnectContext _context;

    public StudentParticipationsController(GIUGermanyConnectContext context)
    {
        _context = context;
    }

    private int? CurrentStudentId()
    {
        if (HttpContext.Session.GetString(DevSession.Role) != DevSession.RoleStudent) return null;
        return HttpContext.Session.GetInt32(DevSession.PersonId);
    }

    public async Task<IActionResult> Interviews()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return Unauthorized();
        return View(await _context.Database.SqlQuery<InterviewViewModel>($@"SELECT [title] AS Title, [date] AS Date, [time] AS Time, [location_mode] AS LocationMode, [outcome] AS Outcome
            FROM dbo.ViewMyInterviews({studentId})").ToListAsync());
    }

    public async Task<IActionResult> Participations()
    {
        var studentId = CurrentStudentId();
        if (studentId == null) return Unauthorized();
        return View(await _context.Database.SqlQuery<ParticipationViewModel>($@"SELECT [title] AS Title, [start_date] AS StartDate, [end_date] AS EndDate, [status] AS Status, [type] AS Type
            FROM dbo.ViewMyParticipations({studentId}) ORDER BY start_date DESC").ToListAsync());
    }
}
