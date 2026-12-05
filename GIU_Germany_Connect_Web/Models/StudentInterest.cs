using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class StudentInterest
{
    public int PersonId { get; set; }

    public string Interest { get; set; } = null!;

    public virtual Student Person { get; set; } = null!;
}
