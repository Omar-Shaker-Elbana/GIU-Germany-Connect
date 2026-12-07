using System.ComponentModel.DataAnnotations;

namespace GIU_Germany_Connect_Web.Models;

// Shape of one row returned by dbo.ViewMyProfile (property names match the aliases used in the controller).
public class StudentProfileViewModel
{
    public int PersonId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? Phone { get; set; }
    public string? AccountStatus { get; set; }
    public string? StudentNo { get; set; }
    public int? CurrentSemester { get; set; }
    public decimal? Gpa { get; set; }
    public string? LanguageLevel { get; set; }
    public string? Cv { get; set; }
    public string? Program { get; set; }
    public string? Department { get; set; }
    public string? Faculty { get; set; }
}

public class UpdateStudentProfileViewModel
{
    [Range(1, 20, ErrorMessage = "Current semester must be a number between 1 and 20.")]
    [Display(Name = "Current Semester")]
    public int CurrentSemester { get; set; }

    [Required(ErrorMessage = "Please choose a language level.")]
    [StringLength(30)]
    [Display(Name = "Language Level")]
    public string LanguageLevel { get; set; } = string.Empty;

    [StringLength(300, ErrorMessage = "The CV link or path can be at most 300 characters.")]
    public string? Cv { get; set; }
}