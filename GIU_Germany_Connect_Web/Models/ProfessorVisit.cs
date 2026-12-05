using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class ProfessorVisit
{
    public int VisitId { get; set; }

    public DateOnly? StartDate { get; set; }

    public DateOnly? EndDate { get; set; }

    public string? Purpose { get; set; }

    public string? TravelArr { get; set; }

    public string? AccommodationArr { get; set; }

    public string? Status { get; set; }

    public string? FollowUpReport { get; set; }

    public int? PartnerProfId { get; set; }

    public int? HostFacultyId { get; set; }

    public int? CoordinatorId { get; set; }

    public int? AgreementId { get; set; }

    public virtual ICollection<AgendaItem> AgendaItems { get; set; } = new List<AgendaItem>();

    public virtual CooperationAgreement? Agreement { get; set; }

    public virtual GiuAcademic? Coordinator { get; set; }

    public virtual Faculty? HostFaculty { get; set; }

    public virtual PartnerProfessor? PartnerProf { get; set; }

    public virtual ICollection<VisitOutcome> VisitOutcomes { get; set; } = new List<VisitOutcome>();
}
