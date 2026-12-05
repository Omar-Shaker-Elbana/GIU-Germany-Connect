using System;
using System.Collections.Generic;

namespace GIU_Germany_Connect_Web.Models;

public partial class CourseEquivalency
{
    public int PartId { get; set; }

    public string HostCourseTitle { get; set; } = null!;

    public decimal? HostCredits { get; set; }

    public decimal? TransferredCredits { get; set; }

    public string? ApprovalStatus { get; set; }

    public int? GiuCourseId { get; set; }

    public virtual Course? GiuCourse { get; set; }

    public virtual Mobility Part { get; set; } = null!;
}
