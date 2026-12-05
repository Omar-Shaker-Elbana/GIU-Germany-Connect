using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class MobilityAgreement
{
    public int AgreementId { get; set; }

    public string? ExchangeTerms { get; set; }

    public string? DoubleDegreeTerms { get; set; }

    public int? SeatQuota { get; set; }

    public string? TuitionArrangement { get; set; }

    public virtual CooperationAgreement Agreement { get; set; } = null!;

    public virtual ICollection<MobAgrSemester> MobAgrSemesters { get; set; } = new List<MobAgrSemester>();

    public virtual ICollection<Program> Programs { get; set; } = new List<Program>();
}
