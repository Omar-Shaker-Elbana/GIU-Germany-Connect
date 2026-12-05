using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class AgendaItem
{
    public int VisitId { get; set; }

    public int SeqNo { get; set; }

    public string? ActivityType { get; set; }

    public string? Title { get; set; }

    public DateTime? DateTime { get; set; }

    public string? Location { get; set; }

    public string? Audience { get; set; }

    public virtual ProfessorVisit Visit { get; set; } = null!;
}
