using System.ComponentModel.DataAnnotations;

namespace GIU_Germany_Connect_Web.Models;

// 1. Cooperation Agreements ViewModels
public class AgreementListRowViewModel
{
    public int AgreementId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string AgreementType { get; set; } = string.Empty;
    public string PartnerUniversity { get; set; } = string.Empty;
    public string CoordinatorName { get; set; } = string.Empty;
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public string Status { get; set; } = string.Empty;
    public bool CanManage { get; set; }
}

public class CreateMobilityAgreementViewModel
{
    [Required(ErrorMessage = "Agreement title is required.")]
    [StringLength(200)]
    public string Title { get; set; } = string.Empty;

    [Required(ErrorMessage = "Agreement scope is required.")]
    [StringLength(500)]
    public string Scope { get; set; } = string.Empty;

    [Required, DataType(DataType.Date)]
    public DateTime StartDate { get; set; } = DateTime.Today;

    [Required, DataType(DataType.Date)]
    public DateTime EndDate { get; set; } = DateTime.Today.AddYears(1);

    [Required(ErrorMessage = "Please select a partner university.")]
    public int PartnerUniId { get; set; }

    [StringLength(500)]
    public string? ExchangeTerms { get; set; }

    [StringLength(500)]
    public string? DoubleDegreeTerms { get; set; }

    [Required(ErrorMessage = "Seat quota is required.")]
    [Range(1, 500, ErrorMessage = "Seat quota must be between 1 and 500.")]
    public int SeatQuota { get; set; } = 10;

    [StringLength(300)]
    public string? TuitionArrangement { get; set; }
}

public class UpdateAgreementStatusViewModel
{
    [Required]
    public int AgreementId { get; set; }

    public string Title { get; set; } = string.Empty;
    public string CurrentStatus { get; set; } = string.Empty;

    [Required(ErrorMessage = "Please select a new status.")]
    public string NewStatus { get; set; } = string.Empty;
}

public class ExpiringAgreementRow
{
    public int AgreementId { get; set; }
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

// 2. Professor Visits ViewModels
public class ScheduleVisitViewModel
{
    [Required(ErrorMessage = "Please select a partner professor.")]
    public int PartnerProfId { get; set; }

    [Required(ErrorMessage = "Please select a host faculty.")]
    public int HostFacultyId { get; set; }

    [Required(ErrorMessage = "Please select an active cooperation agreement.")]
    public int AgreementId { get; set; }

    [Required, DataType(DataType.Date)]
    public DateTime StartDate { get; set; } = DateTime.Today.AddDays(7);

    [Required, DataType(DataType.Date)]
    public DateTime EndDate { get; set; } = DateTime.Today.AddDays(10);

    [Required(ErrorMessage = "Visit purpose is required.")]
    [StringLength(300)]
    public string Purpose { get; set; } = string.Empty;

    [StringLength(300)]
    public string? TravelArr { get; set; }

    [StringLength(300)]
    public string? AccommodationArr { get; set; }
}

public class RequestVisitViewModel
{
    [Required(ErrorMessage = "Please select an active cooperation agreement.")]
    public int AgreementId { get; set; }

    [Required(ErrorMessage = "Please select a host faculty.")]
    public int HostFacultyId { get; set; }

    [Required, DataType(DataType.Date)]
    public DateTime StartDate { get; set; } = DateTime.Today.AddDays(14);

    [Required, DataType(DataType.Date)]
    public DateTime EndDate { get; set; } = DateTime.Today.AddDays(18);

    [Required(ErrorMessage = "Visit purpose is required.")]
    [StringLength(300)]
    public string Purpose { get; set; } = string.Empty;
}

public class VisitDetailsViewModel
{
    public ProfessorVisit Visit { get; set; } = null!;
    public List<AgendaItem> AgendaItems { get; set; } = new();
}

public class CoordinatedVisitRow
{
    public int VisitId { get; set; }
    public string VisitingProfessor { get; set; } = string.Empty;
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
    public string Status { get; set; } = string.Empty;
    public int NumberOfAgendaItems { get; set; }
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