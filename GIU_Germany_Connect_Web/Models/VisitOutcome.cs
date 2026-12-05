using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class VisitOutcome
{
    public int VisitId { get; set; }

    public string Outcome { get; set; } = null!;

    public virtual ProfessorVisit Visit { get; set; } = null!;
}
