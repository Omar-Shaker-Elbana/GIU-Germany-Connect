using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class Person
{
    public int PersonId { get; set; }

    public string FullName { get; set; } = null!;

    public string Email { get; set; } = null!;

    public string? Phone { get; set; }

    public string? AccountStatus { get; set; }

    public string? Password { get; set; }

    public string? ProfilePicture { get; set; }

    public virtual CompanyRep? CompanyRep { get; set; }

    public virtual GiuAcademic? GiuAcademic { get; set; }

    public virtual Interviewer? Interviewer { get; set; }

    public virtual ICollection<Notification> Notifications { get; set; } = new List<Notification>();

    public virtual PartnerProfessor? PartnerProfessor { get; set; }

    public virtual Student? Student { get; set; }

    public virtual TopicProvider? TopicProvider { get; set; }

    public virtual SystemAdmin? SystemAdmin { get; set; }
}
