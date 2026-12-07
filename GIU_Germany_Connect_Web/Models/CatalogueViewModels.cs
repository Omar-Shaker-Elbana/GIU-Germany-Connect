using System.ComponentModel.DataAnnotations;

namespace GIU_Germany_Connect_Web.Models;

public class AddProgramViewModel
{
    [Required(ErrorMessage = "Program name is required.")]
    [StringLength(150, ErrorMessage = "Program name can be at most 150 characters.")]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = "Degree level is required.")]
    [StringLength(30, ErrorMessage = "Degree level can be at most 30 characters.")]
    [RegularExpression("^(Bachelor|Master|PhD)$", ErrorMessage = "Choose a degree level from the list (Bachelor, Master or PhD).")]
    [Display(Name = "Degree Level")]
    public string DegreeLevel { get; set; } = string.Empty;

    [Range(1, 1000, ErrorMessage = "Total credit hours must be between 1 and 1000.")]
    [Display(Name = "Total Credit Hours")]
    public int TotalCreditHours { get; set; }

    [StringLength(500, ErrorMessage = "Description can be at most 500 characters.")]
    public string? Description { get; set; }

    [Required(ErrorMessage = "Please choose a department.")]
    [Display(Name = "Department")]
    public int? DeptId { get; set; }
}

public class AddCourseViewModel
{
    [Required(ErrorMessage = "Course code is required.")]
    [StringLength(20, ErrorMessage = "Course code can be at most 20 characters.")]
    public string Code { get; set; } = string.Empty;

    [Required(ErrorMessage = "Course title is required.")]
    [StringLength(150, ErrorMessage = "Course title can be at most 150 characters.")]
    public string Title { get; set; } = string.Empty;

    [Range(1, 30, ErrorMessage = "Credit hours must be between 1 and 30.")]
    [Display(Name = "Credit Hours")]
    public int CreditHours { get; set; }

    [Range(1, 10, ErrorMessage = "Level must be between 1 and 10.")]
    public int Level { get; set; }

    [Required(ErrorMessage = "Please choose a program.")]
    [Display(Name = "Program")]
    public int? ProgramId { get; set; }
}

public class AddPartnerUniversityViewModel
{
    [Required(ErrorMessage = "University name is required.")]
    [StringLength(150, ErrorMessage = "University name can be at most 150 characters.")]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = "Country is required.")]
    [StringLength(60, ErrorMessage = "Country can be at most 60 characters.")]
    public string Country { get; set; } = string.Empty;

    [Required(ErrorMessage = "City is required.")]
    [StringLength(60, ErrorMessage = "City can be at most 60 characters.")]
    public string City { get; set; } = string.Empty;

    [StringLength(500, ErrorMessage = "Description can be at most 500 characters.")]
    public string? Description { get; set; }

    [Required(ErrorMessage = "Partnership status is required.")]
    [StringLength(30, ErrorMessage = "Partnership status can be at most 30 characters.")]
    [RegularExpression("^(Active|Pending|Inactive)$", ErrorMessage = "Choose a partnership status from the list (Active, Pending or Inactive).")]
    [Display(Name = "Partnership Status")]
    public string PartnershipStatus { get; set; } = string.Empty;

    [StringLength(300, ErrorMessage = "Contact info can be at most 300 characters.")]
    [Display(Name = "Contact Info")]
    public string? ContactInfo { get; set; }
}