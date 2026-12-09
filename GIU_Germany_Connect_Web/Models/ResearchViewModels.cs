using System.ComponentModel.DataAnnotations;

namespace GIU_Germany_Connect_Web.Models;

public class CreateProjectViewModel
{
    [Required, StringLength(200)]
    public string Title { get; set; } = "";
    [Required, StringLength(1000)]
    public string Description { get; set; } = "";
    [Required, DataType(DataType.Date)]
    public DateOnly? StartDate { get; set; }
    [Required, DataType(DataType.Date)]
    public DateOnly? EndDate { get; set; }
    [Required]
    public int? AgreementId { get; set; }
}

public record ProjectSummary(string? Project, string? MyRole, string? ProjectStatus, string? ResearchArea, int Outputs);
