using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class PartnerProgram
{
    public int PprogId { get; set; }

    public string? Name { get; set; }

    public string? DegreeLevel { get; set; }

    public string? Description { get; set; }

    public int? PdeptId { get; set; }

    public virtual PartnerDepartment? Pdept { get; set; }

    public virtual ICollection<Field> Fields { get; set; } = new List<Field>();
}
