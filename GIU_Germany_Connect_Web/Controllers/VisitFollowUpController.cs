using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Helpers;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;

namespace GIU_Germany_Connect_Web.Controllers;

// Cooperation Coordinator: after a professor visit is planned - send the agenda, record outcomes,
// close the visit with its follow-up report.
public class VisitFollowUpController : PortalController
{
    public VisitFollowUpController(GIUGermanyConnectContext context, ILogger<VisitFollowUpController> logger)
        : base(context, logger) { }

    private async Task<ResultSet?> LoadVisitAsync(int id)
    {
        var visit = await Db.QueryAsync(Context_,
            "SELECT V.visit_id, V.status, V.start_date, V.end_date, V.purpose, V.follow_up_report, V.coordinator_id, " +
            "P.full_name AS professor, F.name AS faculty, " +
            "(SELECT COUNT(*) FROM Agenda_Item A WHERE A.visit_id = V.visit_id) AS agenda_items " +
            "FROM Professor_Visit V LEFT JOIN Person P ON P.person_id = V.partner_prof_id " +
            "LEFT JOIN Faculty F ON F.faculty_id = V.host_faculty_id WHERE V.visit_id = @id", ("id", id));
        return visit.IsEmpty ? null : visit;
    }

    private bool IsOwner(ResultSet visit) =>
        visit.Get(visit.Rows[0], "coordinator_id") is { } c && Convert.ToInt32(c) == Me;

    private static IActionResult Denied() =>
        new ObjectResult("Access denied: only the coordinator of this visit can follow it up.") { StatusCode = StatusCodes.Status403Forbidden };

    // GET: /VisitFollowUp/Index/5
    public async Task<IActionResult> Index(int id)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var visit = await LoadVisitAsync(id);
        if (visit == null) return NotFound();
        if (!IsOwner(visit)) return Denied();
        ViewBag.Visit = visit;
        ViewBag.Outcomes = await Db.QueryAsync(Context_, "SELECT outcome AS Outcome FROM Visit_Outcome WHERE visit_id = @id ORDER BY outcome", ("id", id));
        return View();
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Notify(int visitId)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var visit = await LoadVisitAsync(visitId);
        if (visit == null) return NotFound();
        if (!IsOwner(visit)) return Denied();
        var row = visit.Rows[0];
        var status = visit.Text(row, "status");
        var route = new { id = visitId };
        if (status is "Cancelled" or "Completed")
            return Back(nameof(Index), route, false, $"A {status.ToLowerInvariant()} visit no longer needs its agenda sent.");
        if (Convert.ToInt32(visit.Get(row, "agenda_items")) == 0)
            return Back(nameof(Index), route, false, "Add at least one agenda item before sending the agenda.");
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.NotifyVisitAgenda", ("visit_id", visitId)),
            "The agenda was sent to the visiting professor and to you as coordinator.");
        return RedirectToAction(nameof(Index), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> Complete(int visitId, string? report)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var visit = await LoadVisitAsync(visitId);
        if (visit == null) return NotFound();
        if (!IsOwner(visit)) return Denied();
        var route = new { id = visitId };
        var status = visit.Text(visit.Rows[0], "status");
        if (status is "Completed" or "Cancelled" or "Pending")
            return Back(nameof(Index), route, false, status == "Pending"
                ? "Schedule the visit before closing it."
                : $"This visit is already {status.ToLowerInvariant()}.");
        report = Clean(report);
        var problem = await CheckTextAsync(("Follow-up report", report, 1000, true));
        if (problem != null) return Back(nameof(Index), route, false, problem);
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.CompleteProfessorVisit", ("visit_id", visitId), ("follow_up_report", report)),
            "The visit is completed and its follow-up report is saved.");
        return RedirectToAction(nameof(Index), route);
    }

    [HttpPost, ValidateAntiForgeryToken]
    public async Task<IActionResult> AddOutcome(int visitId, string? outcome)
    {
        if (Gate(DevSession.RoleCoordinator) is { } denied) return denied;
        var visit = await LoadVisitAsync(visitId);
        if (visit == null) return NotFound();
        if (!IsOwner(visit)) return Denied();
        var route = new { id = visitId };
        if (visit.Text(visit.Rows[0], "status") == "Cancelled")
            return Back(nameof(Index), route, false, "A cancelled visit cannot have outcomes.");
        outcome = Clean(outcome);
        var problem = await CheckTextAsync(("Outcome", outcome, 200, true));
        if (problem != null) return Back(nameof(Index), route, false, problem);
        await SaveAsync(() => Db.ProcAsync(Context_, "dbo.AddVisitOutcome", ("visit_id", visitId), ("outcome", outcome)),
            "Outcome recorded.", duplicateMessage: "This outcome is already recorded for the visit.");
        return RedirectToAction(nameof(Index), route);
    }
}
