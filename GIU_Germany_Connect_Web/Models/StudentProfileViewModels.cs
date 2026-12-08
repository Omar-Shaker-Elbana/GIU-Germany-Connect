using System.ComponentModel.DataAnnotations;

namespace GIU_Germany_Connect_Web.Models;

// Values shared by the profile edit form, the Add Student form and server-side validation.
public static class StudentProfileOptions
{
    public static readonly string[] LanguageLevels = { "A1", "A2", "B1", "B2", "C1", "C2" };
}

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

// Used by the Admin "Add Student" page. The academic fields use the same allowed values as the
// student profile so a newly created student can edit them without inconsistencies.
public class AddStudentViewModel
{
    [Required(ErrorMessage = "Full name is required.")]
    [StringLength(150, ErrorMessage = "Full name can be at most 150 characters.")]
    [Display(Name = "Full Name")]
    public string FullName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Email is required.")]
    [StringLength(150, ErrorMessage = "Email can be at most 150 characters.")]
    [EmailAddress(ErrorMessage = "Enter a valid email address.")]
    public string Email { get; set; } = string.Empty;

    [StringLength(30, ErrorMessage = "Phone can be at most 30 characters.")]
    public string? Phone { get; set; }

    [StringLength(20, ErrorMessage = "Student number can be at most 20 characters.")]
    [Display(Name = "Student Number")]
    public string? StudentNo { get; set; }

    [Range(1, 20, ErrorMessage = "Current semester must be a number between 1 and 20.")]
    [Display(Name = "Current Semester")]
    public int? CurrentSemester { get; set; }

    [Range(0, 5, ErrorMessage = "GPA must be between 0 and 5.")]
    [Display(Name = "GPA")]
    public decimal? Gpa { get; set; }

    [StringLength(30, ErrorMessage = "Language level can be at most 30 characters.")]
    [Display(Name = "Language Level")]
    public string? LanguageLevel { get; set; }

    [StringLength(300, ErrorMessage = "The CV link or path can be at most 300 characters.")]
    public string? Cv { get; set; }

    [Display(Name = "Program")]
    public int? ProgramId { get; set; }

    [Required(ErrorMessage = "Password is required.")]
    [StringLength(100, ErrorMessage = "Password can be at most 100 characters.")]
    public string Password { get; set; } = string.Empty;
}