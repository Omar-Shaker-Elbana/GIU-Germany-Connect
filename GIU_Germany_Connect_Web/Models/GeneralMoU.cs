using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class GeneralMoU
{
    public int AgreementId { get; set; }

    public string? Intent { get; set; }

    public string? CollabScope { get; set; }

    public string? RenewalTerms { get; set; }

    public virtual CooperationAgreement Agreement { get; set; } = null!;
}
