using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class Giu
{
    public int UniId { get; set; }

    public virtual University Uni { get; set; } = null!;
}
