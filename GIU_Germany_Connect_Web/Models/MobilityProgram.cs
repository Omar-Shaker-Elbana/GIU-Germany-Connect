using System;
using System.Collections.Generic;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Models;

public partial class MobilityProgram
{
    public int OppId { get; set; }

    public string? MobilityType { get; set; }

    public string? Duration { get; set; }

    public int? SendingUniId { get; set; }

    public int? HostUniId { get; set; }

    public virtual University? HostUni { get; set; }

    public virtual Opportunity Opp { get; set; } = null!;

    public virtual University? SendingUni { get; set; }
}
