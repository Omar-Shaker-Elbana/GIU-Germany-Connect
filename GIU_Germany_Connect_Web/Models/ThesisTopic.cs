using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class ThesisTopic
{
    public int OppId { get; set; }

    public string? ExpectedOutcomes { get; set; }

    public string? FundingInfo { get; set; }

    public string? TravelInfo { get; set; }

    public string? AccommodationInfo { get; set; }

    public int? ProviderId { get; set; }

    public int? SupervisorId { get; set; }

    public int? CoSupervisorId { get; set; }

    public virtual PartnerProfessor? CoSupervisor { get; set; }

    public virtual Opportunity Opp { get; set; } = null!;

    public virtual TopicProvider? Provider { get; set; }

    public virtual GiuAcademic? Supervisor { get; set; }

    public virtual ICollection<ResearchArea> Areas { get; set; } = new List<ResearchArea>();
}
