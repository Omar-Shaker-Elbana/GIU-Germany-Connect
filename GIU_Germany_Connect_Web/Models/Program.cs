using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class Program
{
    public int ProgramId { get; set; }

    public string? Name { get; set; }

    public string? DegreeLevel { get; set; }

    public int? TotalCreditHours { get; set; }

    public string? Description { get; set; }

    public int? DeptId { get; set; }

    public virtual ICollection<Course> Courses { get; set; } = new List<Course>();

    public virtual Department? Dept { get; set; }

    public virtual ICollection<Student> Students { get; set; } = new List<Student>();

    public virtual ICollection<MobilityAgreement> Agreements { get; set; } = new List<MobilityAgreement>();

    public virtual ICollection<Field> Fields { get; set; } = new List<Field>();

    public virtual ICollection<Opportunity> Opps { get; set; } = new List<Opportunity>();
}
