using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class ResearchOutput
{
    public int OutputId { get; set; }

    public string? Type { get; set; }

    public string? Title { get; set; }

    public DateOnly? Date { get; set; }

    public string? Reference { get; set; }

    public string? Status { get; set; }

    public int? ProjectId { get; set; }

    public virtual ResearchProject? Project { get; set; }
}
