using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class Interviewer
{
    public int InterviewerId { get; set; }

    public string? Role { get; set; }

    public int? PersonId { get; set; }

    public virtual Person? Person { get; set; }

    public virtual ICollection<Interview> Interviews { get; set; } = new List<Interview>();
}
