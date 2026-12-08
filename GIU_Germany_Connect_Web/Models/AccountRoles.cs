using GIU_Germany_Connect_Web.Data;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Models;

public static class AccountRoles
{
    public static async Task<List<string>> GetAsync(GIUGermanyConnectContext db, int id)
    {
        var person = await db.People.Where(p => p.PersonId == id && p.AccountStatus == "Active")
            .Select(p => new
            {
                Admin = p.SystemAdmin != null,
                Student = p.Student != null,
                Academic = p.GiuAcademic != null,
                Provider = p.TopicProvider != null,
                Professor = p.PartnerProfessor != null,
                Representative = p.CompanyRep != null,
                Interviewer = p.Interviewer != null
            }).SingleOrDefaultAsync();

        var roles = new List<string>();
        if (person == null) return roles;
        if (person.Admin) roles.Add(DevSession.RoleAdmin);
        if (person.Student) roles.Add(DevSession.RoleStudent);
        if (person.Academic) roles.Add(DevSession.RoleCoordinator);
        if (person.Provider) roles.Add(DevSession.RoleTopicProvider);
        if (person.Professor) roles.Add(DevSession.RolePartnerProfessor);
        if (person.Representative) roles.Add("CompanyRep");
        if (person.Interviewer) roles.Add("Interviewer");
        if (roles.Count == 0) roles.Add("User");
        return roles;
    }
}
