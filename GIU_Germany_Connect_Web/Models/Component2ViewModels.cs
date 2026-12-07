using System.ComponentModel.DataAnnotations;

namespace GIU_Germany_Connect_Web.Models;

// 1. Cooperation Agreements ViewModels
public class CreateAgreementViewModel
{
    [Required]
    public string AgreementType { get; set; } = "Mobility"; // Mobility | Research | GeneralMoU

    [Required, StringLength(200)]
    public string Title { get; set; } = string.Empty;

    [Required, StringLength(500)]
    public string Scope { get; set; } = string.Empty;

    [Required, DataType(DataType.Date)]
    public DateTime StartDate { get; set; } = DateTime.Today;

    [Required, DataType(DataType.Date)]
    public DateTime EndDate { get; set; } = DateTime.Today.AddYears(1);

    [Required]
    public int PartnerUniId { get; set; }

    public int? CoordinatorId { get; set; }

    // Mobility fields
    [StringLength(500)]
    public string? ExchangeTerms { get; set; }

    [StringLength(500)]
    public string? DoubleDegreeTerms { get; set; }

    [Range(1, 500)]
    public int? SeatQuota { get; set; } = 10;

    [StringLength(300)]
    public string? TuitionArrangement { get; set; }

    // Research fields
    [StringLength(500)]
    public string? IpTerms { get; set; }

    [StringLength(300)]
    public string? FundingFramework { get; set; }

    // General MoU fields
    [StringLength(500)]
    public string? Intent { get; set; }

    [StringLength(500)]
    public string? CollabScope { get; set; }

    [StringLength(300)]
    public string? RenewalTerms { get; set; }
}

public class AgreementDetailsViewModel
{
    public CooperationAgreement Agreement { get; set; } = null!;
    public string AgreementType { get; set; } = string.Empty;
    public decimal? SeatUsagePercent { get; set; }
    public List<string> LinkedPrograms { get; set; } = new();
    public List<string> LinkedSemesters { get; set; } = new();
    public List<string> LinkedResearchAreas { get; set; } = new();
}

public class ExpiringAgreementRow
{
    public string Agreement { get; set; } = string.Empty;
    public string PartnerUniversity { get; set; } = string.Empty;
    public string Type { get; set; } = string.Empty;
    public DateTime EndDate { get; set; }
    public int DaysRemaining { get; set; }
}

public class PartnerHistoryRow
{
    public string Type { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
    public string? Status { get; set; }
}

// 2. Dashboards & Analytics ViewModels
public class PartnerDashboardRow
{
    public string PartnerUniversity { get; set; } = string.Empty;
    public int ActiveAgreements { get; set; }
    public int Opportunities { get; set; }
    public int AcceptedStudents { get; set; }
    public int Visits { get; set; }
    public int ResearchProjects { get; set; }
}

public class TopPartnerRow
{
    public string PartnerUniversity { get; set; } = string.Empty;
    public int AcceptedStudents { get; set; }
}

public class PartnerActivityRankRow
{
    public string PartnerUniversity { get; set; } = string.Empty;
    public int TotalActivities { get; set; }
    public long ActivityRank { get; set; }
}

public class FacultyDashboardRow
{
    public int NumberOfStudents { get; set; }
    public int NumberOfApplications { get; set; }
    public int AcceptedApplications { get; set; }
    public int ActiveParticipations { get; set; }
    public int ProfessorVisits { get; set; }
    public int ResearchProjects { get; set; }
}

public class MobilityTrendRow
{
    public int Year { get; set; }
    public int NumberOfMobilities { get; set; }
    public int ChangeFromPreviousYear { get; set; }
}

public class AnalyticsDashboardViewModel
{
    public List<PartnerDashboardRow> PartnerStats { get; set; } = new();
    public List<TopPartnerRow> TopPartners { get; set; } = new();
    public List<PartnerActivityRankRow> ActivityRanking { get; set; } = new();
    public List<MobilityTrendRow> MobilityTrends { get; set; } = new();
    public FacultyDashboardRow? FacultyStats { get; set; }
    public int? SelectedFacultyId { get; set; }
    public int TopN { get; set; } = 5;
}

// 3. Professor Visits ViewModels
public class ScheduleVisitViewModel
{
    [Required]
    public int PartnerProfId { get; set; }

    [Required]
    public int HostFacultyId { get; set; }

    public int? CoordinatorId { get; set; }

    [Required]
    public int AgreementId { get; set; }

    [Required, DataType(DataType.Date)]
    public DateTime StartDate { get; set; } = DateTime.Today.AddDays(7);

    [Required, DataType(DataType.Date)]
    public DateTime EndDate { get; set; } = DateTime.Today.AddDays(10);

    [Required, StringLength(300)]
    public string Purpose { get; set; } = string.Empty;

    [StringLength(300)]
    public string? TravelArr { get; set; }

    [StringLength(300)]
    public string? AccommodationArr { get; set; }
}

public class RequestVisitViewModel
{
    [Required]
    public int AgreementId { get; set; }

    [Required]
    public int HostFacultyId { get; set; }

    [Required, DataType(DataType.Date)]
    public DateTime StartDate { get; set; } = DateTime.Today.AddDays(14);

    [Required, DataType(DataType.Date)]
    public DateTime EndDate { get; set; } = DateTime.Today.AddDays(18);

    [Required, StringLength(300)]
    public string Purpose { get; set; } = string.Empty;
}

public class VisitDetailsViewModel
{
    public ProfessorVisit Visit { get; set; } = null!;
    public List<AgendaItem> AgendaItems { get; set; } = new();
    public List<string> Outcomes { get; set; } = new();
}

public class VisitPeriodRow
{
    public string Professor { get; set; } = string.Empty;
    public string University { get; set; } = string.Empty;
    public string HostFaculty { get; set; } = string.Empty;
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public string Status { get; set; } = string.Empty;
    public int NumberOfAgendaItems { get; set; }
}
