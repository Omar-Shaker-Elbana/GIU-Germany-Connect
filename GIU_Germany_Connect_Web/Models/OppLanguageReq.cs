using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class OppLanguageReq
{
    public int OppId { get; set; }

    public string LanguageReq { get; set; } = null!;

    public virtual Opportunity Opp { get; set; } = null!;
}
