using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class CompanyRep
{
    public int PersonId { get; set; }

    public string? CompanyName { get; set; }

    public string? Sector { get; set; }

    public string? Position { get; set; }

    public string? Location { get; set; }

    public virtual ICollection<Opportunity> Opportunities { get; set; } = new List<Opportunity>();

    public virtual Person Person { get; set; } = null!;
}
