using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class FundingOpportunity
{
    public int FundId { get; set; }

    public string? Name { get; set; }

    public string? Agency { get; set; }

    public string? Type { get; set; }

    public decimal? Amount { get; set; }

    public DateOnly? Deadline { get; set; }

    public string? EligibilityConditions { get; set; }

    public string? Status { get; set; }

    public virtual ICollection<Mobility> Parts { get; set; } = new List<Mobility>();

    public virtual ICollection<ResearchProject> Projects { get; set; } = new List<ResearchProject>();
}
