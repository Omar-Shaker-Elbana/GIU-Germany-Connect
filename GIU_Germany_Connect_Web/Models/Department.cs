using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class Department
{
    public int DeptId { get; set; }

    public string? Name { get; set; }

    public string? Description { get; set; }

    public int? FacultyId { get; set; }

    public virtual Faculty? Faculty { get; set; }

    public virtual ICollection<GiuAcademic> GiuAcademics { get; set; } = new List<GiuAcademic>();

    public virtual ICollection<Program> Programs { get; set; } = new List<Program>();
}
