using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class Student
{
    public int PersonId { get; set; }

    public string? StudentNo { get; set; }

    public int? CurrentSemester { get; set; }

    public decimal? Gpa { get; set; }

    public string? LanguageLevel { get; set; }

    public string? Cv { get; set; }

    public int? ProgramId { get; set; }

    public virtual ICollection<Application> Applications { get; set; } = new List<Application>();

    public virtual Person Person { get; set; } = null!;

    public virtual Program? Program { get; set; }

    public virtual ICollection<StudentInterest> StudentInterests { get; set; } = new List<StudentInterest>();

    public virtual ICollection<Course> Courses { get; set; } = new List<Course>();

    public virtual ICollection<Skill> Skills { get; set; } = new List<Skill>();
}
