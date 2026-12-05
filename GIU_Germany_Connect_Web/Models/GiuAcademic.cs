using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class GiuAcademic
{
    public int PersonId { get; set; }

    public string? AcademicRank { get; set; }

    public int? DeptId { get; set; }

    public virtual ICollection<CooperationAgreement> CooperationAgreements { get; set; } = new List<CooperationAgreement>();

    public virtual Department? Dept { get; set; }

    public virtual ICollection<GiuParticipate> GiuParticipates { get; set; } = new List<GiuParticipate>();

    public virtual Person Person { get; set; } = null!;

    public virtual ICollection<ProfessorVisit> ProfessorVisits { get; set; } = new List<ProfessorVisit>();

    public virtual ICollection<ThesisTopic> ThesisTopics { get; set; } = new List<ThesisTopic>();

    public virtual ICollection<ResearchArea> Areas { get; set; } = new List<ResearchArea>();
}
