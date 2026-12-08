namespace GIU_Germany_Connect_Web.Models;

public record PartnerSummary(string PartnerUniversity, int ActiveAgreements, int Opportunities,
    int AcceptedStudents, int Visits, int ResearchProjects);

public record FillRate(string Title, string? Type, int? Capacity, int Accepted, decimal? Percentage);
