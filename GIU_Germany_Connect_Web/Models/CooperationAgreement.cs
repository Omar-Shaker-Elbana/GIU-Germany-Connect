using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class CooperationAgreement
{
    public int AgreementId { get; set; }

    public string? Title { get; set; }

    public string? Scope { get; set; }

    public DateOnly StartDate { get; set; }

    public DateOnly EndDate { get; set; }

    public string? Status { get; set; }

    public int PartnerUniId { get; set; }

    public int? CoordinatorId { get; set; }

    public virtual GiuAcademic? Coordinator { get; set; }

    public virtual GeneralMoU? GeneralMoU { get; set; }

    public virtual MobilityAgreement? MobilityAgreement { get; set; }

    public virtual ICollection<Opportunity> Opportunities { get; set; } = new List<Opportunity>();

    public virtual PartnerUniversity PartnerUni { get; set; } = null!;

    public virtual ICollection<ProfessorVisit> ProfessorVisits { get; set; } = new List<ProfessorVisit>();

    public virtual ResearchAgreement? ResearchAgreement { get; set; }
}
