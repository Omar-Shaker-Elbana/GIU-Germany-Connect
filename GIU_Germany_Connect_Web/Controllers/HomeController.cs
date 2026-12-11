using GIU_Germany_Connect_Web.Data;
using GIU_Germany_Connect_Web.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Diagnostics;

namespace GIU_Germany_Connect_Web.Controllers
{
    public class HomeController : Controller
    {
        private readonly GIUGermanyConnectContext _context;

        public HomeController(GIUGermanyConnectContext context)
        {
            _context = context;
        }

        public async Task<IActionResult> Index()
        {
            var partners = await _context.Database
                .SqlQuery<PartnerSummary>($"SELECT * FROM dbo.GetPartnerDashboard() ORDER BY PartnerUniversity")
                .ToListAsync();

            ViewBag.PartnerUniversities = partners;
            return View();
        }

        public IActionResult Privacy()
        {
            return View();
        }

        [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
        public IActionResult Error()
        {
            return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
        }
    }
}
