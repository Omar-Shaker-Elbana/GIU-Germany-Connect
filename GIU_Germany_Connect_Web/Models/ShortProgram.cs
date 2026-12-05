using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class ShortProgram
{
    public int OppId { get; set; }

    public string? Duration { get; set; }

    public string? Location { get; set; }

    public string? HostingArrangements { get; set; }

    public int? HostUniId { get; set; }

    public virtual University? HostUni { get; set; }

    public virtual Opportunity Opp { get; set; } = null!;
}
