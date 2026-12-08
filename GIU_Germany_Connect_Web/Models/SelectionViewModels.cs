namespace GIU_Germany_Connect_Web.Models;

public class ApplicantViewModel
{
    public int Application { get; set; }
    public string StudentName { get; set; } = string.Empty;
    public string? Program { get; set; }
    public decimal? Gpa { get; set; }
    public DateOnly? ApplicationDate { get; set; }
    public string? Status { get; set; }
    public int UploadedDocuments { get; set; }
}

public class InterviewViewModel
{
    public string Title { get; set; } = string.Empty;
    public DateOnly? Date { get; set; }
    public TimeOnly? Time { get; set; }
    public string? LocationMode { get; set; }
    public string? Outcome { get; set; }
}

public class ParticipationViewModel
{
    public string Title { get; set; } = string.Empty;
    public DateOnly? StartDate { get; set; }
    public DateOnly? EndDate { get; set; }
    public string? Status { get; set; }
    public string Type { get; set; } = string.Empty;
}
