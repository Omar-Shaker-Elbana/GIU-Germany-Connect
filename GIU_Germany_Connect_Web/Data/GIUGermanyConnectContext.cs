using System;
using System.Collections.Generic;
using GIU_Germany_Connect_Web.Models;
using DbProgram = GIU_Germany_Connect_Web.Models.Program;
using Microsoft.EntityFrameworkCore;

namespace GIU_Germany_Connect_Web.Data;

public partial class GIUGermanyConnectContext : DbContext
{
    public GIUGermanyConnectContext(DbContextOptions<GIUGermanyConnectContext> options)
        : base(options)
    {
    }

    public virtual DbSet<AgendaItem> AgendaItems { get; set; }

    public virtual DbSet<Application> Applications { get; set; }

    public virtual DbSet<ApplicationDocument> ApplicationDocuments { get; set; }

    public virtual DbSet<CompanyRep> CompanyReps { get; set; }

    public virtual DbSet<CooperationAgreement> CooperationAgreements { get; set; }

    public virtual DbSet<Course> Courses { get; set; }

    public virtual DbSet<CourseEquivalency> CourseEquivalencies { get; set; }

    public virtual DbSet<Department> Departments { get; set; }

    public virtual DbSet<Faculty> Faculties { get; set; }

    public virtual DbSet<Field> Fields { get; set; }

    public virtual DbSet<FundingOpportunity> FundingOpportunities { get; set; }

    public virtual DbSet<GeneralMoU> GeneralMoUs { get; set; }

    public virtual DbSet<Giu> Gius { get; set; }

    public virtual DbSet<GiuAcademic> GiuAcademics { get; set; }

    public virtual DbSet<GiuParticipate> GiuParticipates { get; set; }

    public virtual DbSet<Interview> Interviews { get; set; }

    public virtual DbSet<Interviewer> Interviewers { get; set; }

    public virtual DbSet<MobAgrSemester> MobAgrSemesters { get; set; }

    public virtual DbSet<Mobility> Mobilities { get; set; }

    public virtual DbSet<MobilityAgreement> MobilityAgreements { get; set; }

    public virtual DbSet<MobilityProgram> MobilityPrograms { get; set; }

    public virtual DbSet<Notification> Notifications { get; set; }

    public virtual DbSet<OppLanguageReq> OppLanguageReqs { get; set; }

    public virtual DbSet<OppRelevantDate> OppRelevantDates { get; set; }

    public virtual DbSet<Opportunity> Opportunities { get; set; }

    public virtual DbSet<Participation> Participations { get; set; }

    public virtual DbSet<PartnerDepartment> PartnerDepartments { get; set; }

    public virtual DbSet<PartnerProfessor> PartnerProfessors { get; set; }

    public virtual DbSet<PartnerProgram> PartnerPrograms { get; set; }

    public virtual DbSet<PartnerUniversity> PartnerUniversities { get; set; }

    public virtual DbSet<Person> People { get; set; }

    public virtual DbSet<SystemAdmin> SystemAdmins { get; set; }

    public virtual DbSet<PpParticipate> PpParticipates { get; set; }

    public virtual DbSet<ProfessorVisit> ProfessorVisits { get; set; }

    public virtual DbSet<DbProgram> Programs { get; set; }

    public virtual DbSet<ProgramParticipation> ProgramParticipations { get; set; }

    public virtual DbSet<ProjectDeadline> ProjectDeadlines { get; set; }

    public virtual DbSet<ResearchAgreement> ResearchAgreements { get; set; }

    public virtual DbSet<ResearchArea> ResearchAreas { get; set; }

    public virtual DbSet<ResearchOutput> ResearchOutputs { get; set; }

    public virtual DbSet<ResearchProject> ResearchProjects { get; set; }

    public virtual DbSet<ShortProgram> ShortPrograms { get; set; }

    public virtual DbSet<Skill> Skills { get; set; }

    public virtual DbSet<Student> Students { get; set; }

    public virtual DbSet<StudentInterest> StudentInterests { get; set; }

    public virtual DbSet<ThesisTopic> ThesisTopics { get; set; }

    public virtual DbSet<TopicProvider> TopicProviders { get; set; }

    public virtual DbSet<University> Universities { get; set; }

    public virtual DbSet<VisitOutcome> VisitOutcomes { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<AgendaItem>(entity =>
        {
            entity.HasKey(e => new { e.VisitId, e.SeqNo }).HasName("PK__Agenda_I__33EC150A29829ED8");

            entity.ToTable("Agenda_Item");

            entity.Property(e => e.VisitId).HasColumnName("visit_id");
            entity.Property(e => e.SeqNo).HasColumnName("seq_no");
            entity.Property(e => e.ActivityType)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("activity_type");
            entity.Property(e => e.Audience)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("audience");
            entity.Property(e => e.DateTime)
                .HasColumnType("datetime")
                .HasColumnName("date_time");
            entity.Property(e => e.Location)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("location");
            entity.Property(e => e.Title)
                .HasMaxLength(200)
                .IsUnicode(false)
                .HasColumnName("title");

            entity.HasOne(d => d.Visit).WithMany(p => p.AgendaItems)
                .HasForeignKey(d => d.VisitId)
                .HasConstraintName("FK__Agenda_It__visit__1C873BEC");
        });

        modelBuilder.Entity<Application>(entity =>
        {
            entity.HasKey(e => e.AppId).HasName("PK__Applicat__6F8A0A3477C8DAA0");

            entity.ToTable("Application");

            entity.HasIndex(e => new { e.StudentId, e.OppId }, "UQ__Applicat__F8AD381064C07011").IsUnique();

            entity.Property(e => e.AppId).HasColumnName("app_id");
            entity.Property(e => e.AppDate)
                .HasDefaultValueSql("(getdate())")
                .HasColumnName("app_date");
            entity.Property(e => e.DecisionDate).HasColumnName("decision_date");
            entity.Property(e => e.Info)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("info");
            entity.Property(e => e.OppId).HasColumnName("opp_id");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.StudentId).HasColumnName("student_id");

            entity.HasOne(d => d.Opp).WithMany(p => p.Applications)
                .HasForeignKey(d => d.OppId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Applicati__opp_i__7755B73D");

            entity.HasOne(d => d.Student).WithMany(p => p.Applications)
                .HasForeignKey(d => d.StudentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Applicati__stude__76619304");
        });

        modelBuilder.Entity<ApplicationDocument>(entity =>
        {
            entity.HasKey(e => new { e.AppId, e.DocType }).HasName("PK__Applicat__034DCE77525DA2D8");

            entity.ToTable("Application_Document");

            entity.Property(e => e.AppId).HasColumnName("app_id");
            entity.Property(e => e.DocType)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("doc_type");
            entity.Property(e => e.FileRef)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("file_ref");
            entity.Property(e => e.UploadDate).HasColumnName("upload_date");

            entity.HasOne(d => d.App).WithMany(p => p.ApplicationDocuments)
                .HasForeignKey(d => d.AppId)
                .HasConstraintName("FK__Applicati__app_i__7A3223E8");
        });

        modelBuilder.Entity<CompanyRep>(entity =>
        {
            entity.HasKey(e => e.PersonId).HasName("PK__Company___543848DFB11B25D5");

            entity.ToTable("Company_Rep");

            entity.Property(e => e.PersonId)
                .ValueGeneratedNever()
                .HasColumnName("person_id");
            entity.Property(e => e.CompanyName)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("company_name");
            entity.Property(e => e.Location)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("location");
            entity.Property(e => e.Position)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("position");
            entity.Property(e => e.Sector)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("sector");

            entity.HasOne(d => d.Person).WithOne(p => p.CompanyRep)
                .HasForeignKey<CompanyRep>(d => d.PersonId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Company_R__perso__6FE99F9F");
        });

        modelBuilder.Entity<CooperationAgreement>(entity =>
        {
            entity.HasKey(e => e.AgreementId).HasName("PK__Cooperat__A476FBDFA97A1D2A");

            entity.ToTable("Cooperation_Agreement");

            entity.Property(e => e.AgreementId).HasColumnName("agreement_id");
            entity.Property(e => e.CoordinatorId).HasColumnName("coordinator_id");
            entity.Property(e => e.EndDate).HasColumnName("end_date");
            entity.Property(e => e.PartnerUniId).HasColumnName("partner_uni_id");
            entity.Property(e => e.Scope)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("scope");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.Status)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.Title)
                .HasMaxLength(200)
                .IsUnicode(false)
                .HasColumnName("title");

            entity.HasOne(d => d.Coordinator).WithMany(p => p.CooperationAgreements)
                .HasForeignKey(d => d.CoordinatorId)
                .HasConstraintName("FK__Cooperati__coord__2EDAF651");

            entity.HasOne(d => d.PartnerUni).WithMany(p => p.CooperationAgreements)
                .HasForeignKey(d => d.PartnerUniId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Cooperati__partn__2DE6D218");
        });

        modelBuilder.Entity<Course>(entity =>
        {
            entity.HasKey(e => e.CourseId).HasName("PK__Course__8F1EF7AE034786F1");

            entity.ToTable("Course");

            entity.HasIndex(e => e.Code, "UQ__Course__357D4CF9F7629E81").IsUnique();

            entity.Property(e => e.CourseId).HasColumnName("course_id");
            entity.Property(e => e.Code)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("code");
            entity.Property(e => e.CreditHours).HasColumnName("credit_hours");
            entity.Property(e => e.Level).HasColumnName("level");
            entity.Property(e => e.ProgramId).HasColumnName("program_id");
            entity.Property(e => e.Title)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("title");

            entity.HasOne(d => d.Program).WithMany(p => p.Courses)
                .HasForeignKey(d => d.ProgramId)
                .HasConstraintName("FK__Course__program___02084FDA");

            entity.HasMany(d => d.Courses).WithMany(p => p.PrereqCourses)
                .UsingEntity<Dictionary<string, object>>(
                    "Prerequisite",
                    r => r.HasOne<Course>().WithMany()
                        .HasForeignKey("CourseId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Prerequis__cours__05D8E0BE"),
                    l => l.HasOne<Course>().WithMany()
                        .HasForeignKey("PrereqCourseId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Prerequis__prere__06CD04F7"),
                    j =>
                    {
                        j.HasKey("CourseId", "PrereqCourseId").HasName("PK__Prerequi__06CA206BC6CE2325");
                        j.ToTable("Prerequisite");
                        j.IndexerProperty<int>("CourseId").HasColumnName("course_id");
                        j.IndexerProperty<int>("PrereqCourseId").HasColumnName("prereq_course_id");
                    });

            entity.HasMany(d => d.PrereqCourses).WithMany(p => p.Courses)
                .UsingEntity<Dictionary<string, object>>(
                    "Prerequisite",
                    r => r.HasOne<Course>().WithMany()
                        .HasForeignKey("PrereqCourseId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Prerequis__prere__06CD04F7"),
                    l => l.HasOne<Course>().WithMany()
                        .HasForeignKey("CourseId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Prerequis__cours__05D8E0BE"),
                    j =>
                    {
                        j.HasKey("CourseId", "PrereqCourseId").HasName("PK__Prerequi__06CA206BC6CE2325");
                        j.ToTable("Prerequisite");
                        j.IndexerProperty<int>("CourseId").HasColumnName("course_id");
                        j.IndexerProperty<int>("PrereqCourseId").HasColumnName("prereq_course_id");
                    });
        });

        modelBuilder.Entity<CourseEquivalency>(entity =>
        {
            entity.HasKey(e => new { e.PartId, e.HostCourseTitle }).HasName("PK__Course_E__17BAA051CC0FA60B");

            entity.ToTable("Course_Equivalency");

            entity.Property(e => e.PartId).HasColumnName("part_id");
            entity.Property(e => e.HostCourseTitle)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("host_course_title");
            entity.Property(e => e.ApprovalStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("approval_status");
            entity.Property(e => e.GiuCourseId).HasColumnName("giu_course_id");
            entity.Property(e => e.HostCredits)
                .HasColumnType("decimal(4, 1)")
                .HasColumnName("host_credits");
            entity.Property(e => e.TransferredCredits)
                .HasColumnType("decimal(4, 1)")
                .HasColumnName("transferred_credits");

            entity.HasOne(d => d.GiuCourse).WithMany(p => p.CourseEquivalencies)
                .HasForeignKey(d => d.GiuCourseId)
                .HasConstraintName("FK__Course_Eq__giu_c__10216507");

            entity.HasOne(d => d.Part).WithMany(p => p.CourseEquivalencies)
                .HasForeignKey(d => d.PartId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Course_Eq__part___0F2D40CE");
        });

        modelBuilder.Entity<Department>(entity =>
        {
            entity.HasKey(e => e.DeptId).HasName("PK__Departme__DCA65974CA9BD278");

            entity.ToTable("Department");

            entity.Property(e => e.DeptId).HasColumnName("dept_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.FacultyId).HasColumnName("faculty_id");
            entity.Property(e => e.Name)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("name");

            entity.HasOne(d => d.Faculty).WithMany(p => p.Departments)
                .HasForeignKey(d => d.FacultyId)
                .HasConstraintName("FK__Departmen__facul__5165187F");
        });

        modelBuilder.Entity<Faculty>(entity =>
        {
            entity.HasKey(e => e.FacultyId).HasName("PK__Faculty__7B00413C4D929232");

            entity.ToTable("Faculty");

            entity.Property(e => e.FacultyId).HasColumnName("faculty_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Field>(entity =>
        {
            entity.HasKey(e => e.FieldId).HasName("PK__Field__1BB6F43E56FE2A51");

            entity.ToTable("Field");

            entity.Property(e => e.FieldId).HasColumnName("field_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("name");
        });

        modelBuilder.Entity<FundingOpportunity>(entity =>
        {
            entity.HasKey(e => e.FundId).HasName("PK__Funding___B3D223957F92E192");

            entity.ToTable("Funding_Opportunity");

            entity.Property(e => e.FundId).HasColumnName("fund_id");
            entity.Property(e => e.Agency)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("agency");
            entity.Property(e => e.Amount)
                .HasColumnType("decimal(15, 2)")
                .HasColumnName("amount");
            entity.Property(e => e.Deadline).HasColumnName("deadline");
            entity.Property(e => e.EligibilityConditions)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("eligibility_conditions");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("name");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.Type)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("type");

            entity.HasMany(d => d.Parts).WithMany(p => p.Funds)
                .UsingEntity<Dictionary<string, object>>(
                    "FundSupportsMobility",
                    r => r.HasOne<Mobility>().WithMany()
                        .HasForeignKey("PartId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Fund_Supp__part___3BFFE745"),
                    l => l.HasOne<FundingOpportunity>().WithMany()
                        .HasForeignKey("FundId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Fund_Supp__fund___3B0BC30C"),
                    j =>
                    {
                        j.HasKey("FundId", "PartId").HasName("PK__Fund_Sup__29DC1C3E31B06E13");
                        j.ToTable("Fund_Supports_Mobility");
                        j.IndexerProperty<int>("FundId").HasColumnName("fund_id");
                        j.IndexerProperty<int>("PartId").HasColumnName("part_id");
                    });
        });

        modelBuilder.Entity<GeneralMoU>(entity =>
        {
            entity.HasKey(e => e.AgreementId).HasName("PK__General___A476FBDF58769755");

            entity.ToTable("General_MoU");

            entity.Property(e => e.AgreementId)
                .ValueGeneratedNever()
                .HasColumnName("agreement_id");
            entity.Property(e => e.CollabScope)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("collab_scope");
            entity.Property(e => e.Intent)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("intent");
            entity.Property(e => e.RenewalTerms)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("renewal_terms");

            entity.HasOne(d => d.Agreement).WithOne(p => p.GeneralMoU)
                .HasForeignKey<GeneralMoU>(d => d.AgreementId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__General_M__agree__42E1EEFE");
        });

        modelBuilder.Entity<Giu>(entity =>
        {
            entity.HasKey(e => e.UniId).HasName("PK__GIU__5D928CDEB23C98C2");

            entity.ToTable("GIU");

            entity.Property(e => e.UniId)
                .ValueGeneratedNever()
                .HasColumnName("uni_id");

            entity.HasOne(d => d.Uni).WithOne(p => p.Giu)
                .HasForeignKey<Giu>(d => d.UniId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__GIU__uni_id__236943A5");
        });

        modelBuilder.Entity<GiuAcademic>(entity =>
        {
            entity.HasKey(e => e.PersonId).HasName("PK__GIU_Acad__543848DF6897E916");

            entity.ToTable("GIU_Academic");

            entity.Property(e => e.PersonId)
                .ValueGeneratedNever()
                .HasColumnName("person_id");
            entity.Property(e => e.AcademicRank)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("academic_rank");
            entity.Property(e => e.DeptId).HasColumnName("dept_id");

            entity.HasOne(d => d.Dept).WithMany(p => p.GiuAcademics)
                .HasForeignKey(d => d.DeptId)
                .HasConstraintName("FK_GIU_Academic_dept_id");

            entity.HasOne(d => d.Person).WithOne(p => p.GiuAcademic)
                .HasForeignKey<GiuAcademic>(d => d.PersonId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__GIU_Acade__perso__68487DD7");

            entity.HasMany(d => d.Areas).WithMany(p => p.Academics)
                .UsingEntity<Dictionary<string, object>>(
                    "GiuInterest",
                    r => r.HasOne<ResearchArea>().WithMany()
                        .HasForeignKey("AreaId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__GIU_Inter__area___1CBC4616"),
                    l => l.HasOne<GiuAcademic>().WithMany()
                        .HasForeignKey("AcademicId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__GIU_Inter__acade__1BC821DD"),
                    j =>
                    {
                        j.HasKey("AcademicId", "AreaId").HasName("PK__GIU_Inte__67FC1FA2A1C0B267");
                        j.ToTable("GIU_Interest");
                        j.IndexerProperty<int>("AcademicId").HasColumnName("academic_id");
                        j.IndexerProperty<int>("AreaId").HasColumnName("area_id");
                    });
        });

        modelBuilder.Entity<GiuParticipate>(entity =>
        {
            entity.HasKey(e => new { e.AcademicId, e.ProjectId }).HasName("PK__GIU_Part__25BE50953EAD5EF5");

            entity.ToTable("GIU_Participates");

            entity.Property(e => e.AcademicId).HasColumnName("academic_id");
            entity.Property(e => e.ProjectId).HasColumnName("project_id");
            entity.Property(e => e.Role)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("role");

            entity.HasOne(d => d.Academic).WithMany(p => p.GiuParticipates)
                .HasForeignKey(d => d.AcademicId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__GIU_Parti__acade__29E1370A");

            entity.HasOne(d => d.Project).WithMany(p => p.GiuParticipates)
                .HasForeignKey(d => d.ProjectId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__GIU_Parti__proje__2AD55B43");
        });

        modelBuilder.Entity<Interview>(entity =>
        {
            entity.HasKey(e => e.InterviewId).HasName("PK__Intervie__141E55522C191F86");

            entity.ToTable("Interview");

            entity.Property(e => e.InterviewId).HasColumnName("interview_id");
            entity.Property(e => e.AppId).HasColumnName("app_id");
            entity.Property(e => e.Date).HasColumnName("date");
            entity.Property(e => e.LocationMode)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("location_mode");
            entity.Property(e => e.Notes)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("notes");
            entity.Property(e => e.Outcome)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("outcome");
            entity.Property(e => e.Time).HasColumnName("time");

            entity.HasOne(d => d.App).WithMany(p => p.Interviews)
                .HasForeignKey(d => d.AppId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Interview__app_i__7D0E9093");
        });

        modelBuilder.Entity<Interviewer>(entity =>
        {
            entity.HasKey(e => e.InterviewerId).HasName("PK__Intervie__7D1E9EDF5BA82966");

            entity.ToTable("Interviewer");

            entity.HasIndex(e => e.PersonId, "UQ__Intervie__543848DE87707D73").IsUnique();

            entity.Property(e => e.InterviewerId).HasColumnName("interviewer_id");
            entity.Property(e => e.PersonId).HasColumnName("person_id");
            entity.Property(e => e.Role)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("role");

            entity.HasOne(d => d.Person).WithOne(p => p.Interviewer)
                .HasForeignKey<Interviewer>(d => d.PersonId)
                .HasConstraintName("FK__Interview__perso__73BA3083");

            entity.HasMany(d => d.Interviews).WithMany(p => p.Interviewers)
                .UsingEntity<Dictionary<string, object>>(
                    "ConductsInterview",
                    r => r.HasOne<Interview>().WithMany()
                        .HasForeignKey("InterviewId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Conducts___inter__00DF2177"),
                    l => l.HasOne<Interviewer>().WithMany()
                        .HasForeignKey("InterviewerId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Conducts___inter__7FEAFD3E"),
                    j =>
                    {
                        j.HasKey("InterviewerId", "InterviewId").HasName("PK__Conducts__4C5F7B8ADBD67BE3");
                        j.ToTable("Conducts_Interview");
                        j.IndexerProperty<int>("InterviewerId").HasColumnName("interviewer_id");
                        j.IndexerProperty<int>("InterviewId").HasColumnName("interview_id");
                    });
        });

        modelBuilder.Entity<MobAgrSemester>(entity =>
        {
            entity.HasKey(e => new { e.AgreementId, e.Semester }).HasName("PK__Mob_Agr___846EB070A00EFF32");

            entity.ToTable("Mob_Agr_Semester");

            entity.Property(e => e.AgreementId).HasColumnName("agreement_id");
            entity.Property(e => e.Semester)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("semester");

            entity.HasOne(d => d.Agreement).WithMany(p => p.MobAgrSemesters)
                .HasForeignKey(d => d.AgreementId)
                .HasConstraintName("FK__Mob_Agr_S__agree__3587F3E0");
        });

        modelBuilder.Entity<Mobility>(entity =>
        {
            entity.HasKey(e => e.PartId).HasName("PK__Mobility__A0E3FAB84CEF9C55");

            entity.ToTable("Mobility");

            entity.Property(e => e.PartId)
                .ValueGeneratedNever()
                .HasColumnName("part_id");
            entity.Property(e => e.DuringStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("during_status");
            entity.Property(e => e.FinalOutcome)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("final_outcome");
            entity.Property(e => e.HostUniId).HasColumnName("host_uni_id");
            entity.Property(e => e.PostStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("post_status");
            entity.Property(e => e.PreTravelStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("pre_travel_status");

            entity.HasOne(d => d.HostUni).WithMany(p => p.Mobilities)
                .HasForeignKey(d => d.HostUniId)
                .HasConstraintName("FK__Mobility__host_u__09746778");

            entity.HasOne(d => d.Part).WithOne(p => p.Mobility)
                .HasForeignKey<Mobility>(d => d.PartId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Mobility__part_i__0880433F");
        });

        modelBuilder.Entity<MobilityAgreement>(entity =>
        {
            entity.HasKey(e => e.AgreementId).HasName("PK__Mobility__A476FBDFBD94DEDA");

            entity.ToTable("Mobility_Agreement");

            entity.Property(e => e.AgreementId)
                .ValueGeneratedNever()
                .HasColumnName("agreement_id");
            entity.Property(e => e.DoubleDegreeTerms)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("double_degree_terms");
            entity.Property(e => e.ExchangeTerms)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("exchange_terms");
            entity.Property(e => e.SeatQuota).HasColumnName("seat_quota");
            entity.Property(e => e.TuitionArrangement)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("tuition_arrangement");

            entity.HasOne(d => d.Agreement).WithOne(p => p.MobilityAgreement)
                .HasForeignKey<MobilityAgreement>(d => d.AgreementId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Mobility___agree__32AB8735");

            entity.HasMany(d => d.Programs).WithMany(p => p.Agreements)
                .UsingEntity<Dictionary<string, object>>(
                    "MobAgrProgram",
                    r => r.HasOne<DbProgram>().WithMany()
                        .HasForeignKey("ProgramId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Mob_Agr_P__progr__395884C4"),
                    l => l.HasOne<MobilityAgreement>().WithMany()
                        .HasForeignKey("AgreementId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Mob_Agr_P__agree__3864608B"),
                    j =>
                    {
                        j.HasKey("AgreementId", "ProgramId").HasName("PK__Mob_Agr___77D172D56FE0FCF2");
                        j.ToTable("Mob_Agr_Program");
                        j.IndexerProperty<int>("AgreementId").HasColumnName("agreement_id");
                        j.IndexerProperty<int>("ProgramId").HasColumnName("program_id");
                    });
        });

        modelBuilder.Entity<MobilityProgram>(entity =>
        {
            entity.HasKey(e => e.OppId).HasName("PK__Mobility__29E3E8BC0D87C0A4");

            entity.ToTable("Mobility_Program");

            entity.Property(e => e.OppId)
                .ValueGeneratedNever()
                .HasColumnName("opp_id");
            entity.Property(e => e.Duration)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("duration");
            entity.Property(e => e.HostUniId).HasColumnName("host_uni_id");
            entity.Property(e => e.MobilityType)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("mobility_type");
            entity.Property(e => e.SendingUniId).HasColumnName("sending_uni_id");

            entity.HasOne(d => d.HostUni).WithMany(p => p.MobilityProgramHostUnis)
                .HasForeignKey(d => d.HostUniId)
                .HasConstraintName("FK__Mobility___host___70A8B9AE");

            entity.HasOne(d => d.Opp).WithOne(p => p.MobilityProgram)
                .HasForeignKey<MobilityProgram>(d => d.OppId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Mobility___opp_i__6EC0713C");

            entity.HasOne(d => d.SendingUni).WithMany(p => p.MobilityProgramSendingUnis)
                .HasForeignKey(d => d.SendingUniId)
                .HasConstraintName("FK__Mobility___sendi__6FB49575");
        });

        modelBuilder.Entity<Notification>(entity =>
        {
            entity.HasKey(e => e.NotifId).HasName("PK__Notifica__CDF18E6C91596810");

            entity.ToTable("Notification");

            entity.Property(e => e.NotifId).HasColumnName("notif_id");
            entity.Property(e => e.Category)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("category");
            entity.Property(e => e.Message)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("message");
            entity.Property(e => e.ReadStatus)
                .HasMaxLength(10)
                .IsUnicode(false)
                .HasDefaultValue("Unread")
                .HasColumnName("read_status");
            entity.Property(e => e.RecipientId).HasColumnName("recipient_id");
            entity.Property(e => e.Timestamp)
                .HasDefaultValueSql("(getdate())")
                .HasColumnType("datetime")
                .HasColumnName("timestamp");
            entity.Property(e => e.Urgency)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("urgency");

            entity.HasOne(d => d.Recipient).WithMany(p => p.Notifications)
                .HasForeignKey(d => d.RecipientId)
                .HasConstraintName("FK__Notificat__recip__7D439ABD");
        });

        modelBuilder.Entity<OppLanguageReq>(entity =>
        {
            entity.HasKey(e => new { e.OppId, e.LanguageReq }).HasName("PK__Opp_Lang__D91DBDF760B1FF8E");

            entity.ToTable("Opp_Language_Req");

            entity.Property(e => e.OppId).HasColumnName("opp_id");
            entity.Property(e => e.LanguageReq)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("language_req");

            entity.HasOne(d => d.Opp).WithMany(p => p.OppLanguageReqs)
                .HasForeignKey(d => d.OppId)
                .HasConstraintName("FK__Opp_Langu__opp_i__4B7734FF");
        });

        modelBuilder.Entity<OppRelevantDate>(entity =>
        {
            entity.HasKey(e => new { e.OppId, e.RelevantDate }).HasName("PK__Opp_Rele__041392FF179FCE8E");

            entity.ToTable("Opp_Relevant_Date");

            entity.Property(e => e.OppId).HasColumnName("opp_id");
            entity.Property(e => e.RelevantDate).HasColumnName("relevant_date");

            entity.HasOne(d => d.Opp).WithMany(p => p.OppRelevantDates)
                .HasForeignKey(d => d.OppId)
                .HasConstraintName("FK__Opp_Relev__opp_i__4E53A1AA");
        });

        modelBuilder.Entity<Opportunity>(entity =>
        {
            entity.HasKey(e => e.OppId).HasName("PK__Opportun__29E3E8BC574B4837");

            entity.ToTable("Opportunity");

            entity.Property(e => e.OppId).HasColumnName("opp_id");
            entity.Property(e => e.AgreementId).HasColumnName("agreement_id");
            entity.Property(e => e.AppCloseDate).HasColumnName("app_close_date");
            entity.Property(e => e.AppOpenDate).HasColumnName("app_open_date");
            entity.Property(e => e.Capacity).HasColumnName("capacity");
            entity.Property(e => e.Description)
                .HasMaxLength(1000)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.LocationMode)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("location_mode");
            entity.Property(e => e.OfferedByRepId).HasColumnName("offered_by_rep_id");
            entity.Property(e => e.Status)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.Title)
                .HasMaxLength(200)
                .IsUnicode(false)
                .HasColumnName("title");
            entity.Property(e => e.Type)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("type");

            entity.HasOne(d => d.Agreement).WithMany(p => p.Opportunities)
                .HasForeignKey(d => d.AgreementId)
                .HasConstraintName("FK__Opportuni__agree__47A6A41B");

            entity.HasOne(d => d.OfferedByRep).WithMany(p => p.Opportunities)
                .HasForeignKey(d => d.OfferedByRepId)
                .HasConstraintName("FK__Opportuni__offer__489AC854");

            entity.HasMany(d => d.Courses).WithMany(p => p.Opps)
                .UsingEntity<Dictionary<string, object>>(
                    "OppPrereqCourse",
                    r => r.HasOne<Course>().WithMany()
                        .HasForeignKey("CourseId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Prere__cours__59C55456"),
                    l => l.HasOne<Opportunity>().WithMany()
                        .HasForeignKey("OppId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Prere__opp_i__58D1301D"),
                    j =>
                    {
                        j.HasKey("OppId", "CourseId").HasName("PK__Opp_Prer__D11207C6ECF27F2D");
                        j.ToTable("Opp_Prereq_Course");
                        j.IndexerProperty<int>("OppId").HasColumnName("opp_id");
                        j.IndexerProperty<int>("CourseId").HasColumnName("course_id");
                    });

            entity.HasMany(d => d.Fields).WithMany(p => p.Opps)
                .UsingEntity<Dictionary<string, object>>(
                    "OppField",
                    r => r.HasOne<Field>().WithMany()
                        .HasForeignKey("FieldId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Field__field__5224328E"),
                    l => l.HasOne<Opportunity>().WithMany()
                        .HasForeignKey("OppId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Field__opp_i__51300E55"),
                    j =>
                    {
                        j.HasKey("OppId", "FieldId").HasName("PK__Opp_Fiel__D85887FF27AEEBE8");
                        j.ToTable("Opp_Field");
                        j.IndexerProperty<int>("OppId").HasColumnName("opp_id");
                        j.IndexerProperty<int>("FieldId").HasColumnName("field_id");
                    });

            entity.HasMany(d => d.Programs).WithMany(p => p.Opps)
                .UsingEntity<Dictionary<string, object>>(
                    "OppEligibleProgram",
                    r => r.HasOne<DbProgram>().WithMany()
                        .HasForeignKey("ProgramId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Eligi__progr__55F4C372"),
                    l => l.HasOne<Opportunity>().WithMany()
                        .HasForeignKey("OppId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Eligi__opp_i__55009F39"),
                    j =>
                    {
                        j.HasKey("OppId", "ProgramId").HasName("PK__Opp_Elig__FA4461B63BCBA99E");
                        j.ToTable("Opp_Eligible_Program");
                        j.IndexerProperty<int>("OppId").HasColumnName("opp_id");
                        j.IndexerProperty<int>("ProgramId").HasColumnName("program_id");
                    });

            entity.HasMany(d => d.Skills).WithMany(p => p.Opps)
                .UsingEntity<Dictionary<string, object>>(
                    "OppSkill",
                    r => r.HasOne<Skill>().WithMany()
                        .HasForeignKey("SkillId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Skill__skill__5D95E53A"),
                    l => l.HasOne<Opportunity>().WithMany()
                        .HasForeignKey("OppId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Opp_Skill__opp_i__5CA1C101"),
                    j =>
                    {
                        j.HasKey("OppId", "SkillId").HasName("PK__Opp_Skil__A658408B1D5BDE1E");
                        j.ToTable("Opp_Skill");
                        j.IndexerProperty<int>("OppId").HasColumnName("opp_id");
                        j.IndexerProperty<int>("SkillId").HasColumnName("skill_id");
                    });
        });

        modelBuilder.Entity<Participation>(entity =>
        {
            entity.HasKey(e => e.PartId).HasName("PK__Particip__A0E3FAB8EC654822");

            entity.ToTable("Participation");

            entity.HasIndex(e => e.AppId, "UQ__Particip__6F8A0A35F2D3175A").IsUnique();

            entity.Property(e => e.PartId).HasColumnName("part_id");
            entity.Property(e => e.AppId).HasColumnName("app_id");
            entity.Property(e => e.EndDate).HasColumnName("end_date");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("status");

            entity.HasOne(d => d.App).WithOne(p => p.Participation)
                .HasForeignKey<Participation>(d => d.AppId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Participa__app_i__05A3D694");
        });

        modelBuilder.Entity<PartnerDepartment>(entity =>
        {
            entity.HasKey(e => e.PdeptId).HasName("PK__Partner___89D86997EFEE7245");

            entity.ToTable("Partner_Department");

            entity.Property(e => e.PdeptId).HasColumnName("pdept_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("name");
            entity.Property(e => e.PartnerUniId).HasColumnName("partner_uni_id");

            entity.HasOne(d => d.PartnerUni).WithMany(p => p.PartnerDepartments)
                .HasForeignKey(d => d.PartnerUniId)
                .HasConstraintName("FK__Partner_D__partn__5BE2A6F2");
        });

        modelBuilder.Entity<PartnerProfessor>(entity =>
        {
            entity.HasKey(e => e.PersonId).HasName("PK__Partner___543848DF96117C82");

            entity.ToTable("Partner_Professor");

            entity.Property(e => e.PersonId)
                .ValueGeneratedNever()
                .HasColumnName("person_id");
            entity.Property(e => e.PdeptId).HasColumnName("pdept_id");
            entity.Property(e => e.Title)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("title");

            entity.HasOne(d => d.Pdept).WithMany(p => p.PartnerProfessors)
                .HasForeignKey(d => d.PdeptId)
                .HasConstraintName("FK_Partner_Professor_pdept_id");

            entity.HasOne(d => d.Person).WithOne(p => p.PartnerProfessor)
                .HasForeignKey<PartnerProfessor>(d => d.PersonId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Partner_P__perso__6C190EBB");

            entity.HasMany(d => d.Areas).WithMany(p => p.PartnerProfs)
                .UsingEntity<Dictionary<string, object>>(
                    "PpInterest",
                    r => r.HasOne<ResearchArea>().WithMany()
                        .HasForeignKey("AreaId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__PP_Intere__area___208CD6FA"),
                    l => l.HasOne<PartnerProfessor>().WithMany()
                        .HasForeignKey("PartnerProfId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__PP_Intere__partn__1F98B2C1"),
                    j =>
                    {
                        j.HasKey("PartnerProfId", "AreaId").HasName("PK__PP_Inter__004A951911D0FA57");
                        j.ToTable("PP_Interest");
                        j.IndexerProperty<int>("PartnerProfId").HasColumnName("partner_prof_id");
                        j.IndexerProperty<int>("AreaId").HasColumnName("area_id");
                    });
        });

        modelBuilder.Entity<PartnerProgram>(entity =>
        {
            entity.HasKey(e => e.PprogId).HasName("PK__Partner___B37BEC580FFBE9C6");

            entity.ToTable("Partner_Program");

            entity.Property(e => e.PprogId).HasColumnName("pprog_id");
            entity.Property(e => e.DegreeLevel)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("degree_level");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("name");
            entity.Property(e => e.PdeptId).HasColumnName("pdept_id");

            entity.HasOne(d => d.Pdept).WithMany(p => p.PartnerPrograms)
                .HasForeignKey(d => d.PdeptId)
                .HasConstraintName("FK__Partner_P__pdept__2645B050");

            entity.HasMany(d => d.Fields).WithMany(p => p.Pprogs)
                .UsingEntity<Dictionary<string, object>>(
                    "PartnerProgramField",
                    r => r.HasOne<Field>().WithMany()
                        .HasForeignKey("FieldId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Partner_P__field__2A164134"),
                    l => l.HasOne<PartnerProgram>().WithMany()
                        .HasForeignKey("PprogId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Partner_P__pprog__29221CFB"),
                    j =>
                    {
                        j.HasKey("PprogId", "FieldId").HasName("PK__Partner___42C0831BFA7B5D0A");
                        j.ToTable("Partner_Program_Field");
                        j.IndexerProperty<int>("PprogId").HasColumnName("pprog_id");
                        j.IndexerProperty<int>("FieldId").HasColumnName("field_id");
                    });
        });

        modelBuilder.Entity<PartnerUniversity>(entity =>
        {
            entity.HasKey(e => e.UniId).HasName("PK__Partner___5D928CDEFB7A5A99");

            entity.ToTable("Partner_University");

            entity.Property(e => e.UniId)
                .ValueGeneratedNever()
                .HasColumnName("uni_id");
            entity.Property(e => e.ContactInfo)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("contact_info");
            entity.Property(e => e.PartnershipStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("partnership_status");

            entity.HasOne(d => d.Uni).WithOne(p => p.PartnerUniversity)
                .HasForeignKey<PartnerUniversity>(d => d.UniId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Partner_U__uni_i__59063A47");
        });

        modelBuilder.Entity<Person>(entity =>
        {
            entity.HasKey(e => e.PersonId).HasName("PK__Person__543848DF42764FBA");

            entity.ToTable("Person");

            entity.HasIndex(e => e.Email, "UQ__Person__AB6E616470180340").IsUnique();

            entity.Property(e => e.PersonId).HasColumnName("person_id");
            entity.Property(e => e.AccountStatus)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasDefaultValue("Active")
                .HasColumnName("account_status");
            entity.Property(e => e.Email)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("email");
            entity.Property(e => e.FullName)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("full_name");
            entity.Property(e => e.Phone)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("phone");
            entity.Property(e => e.Password)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("password");
            entity.Property(e => e.ProfilePicture)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("profile_picture");
        });

        modelBuilder.Entity<SystemAdmin>(entity =>
        {
            entity.HasKey(e => e.PersonId).HasName("PK_System_Admin");
            entity.ToTable("System_Admin");
            entity.Property(e => e.PersonId).ValueGeneratedNever().HasColumnName("person_id");

            entity.HasOne(d => d.Person).WithOne(p => p.SystemAdmin)
                .HasForeignKey<SystemAdmin>(d => d.PersonId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_System_Admin_Person");
        });

        modelBuilder.Entity<PpParticipate>(entity =>
        {
            entity.HasKey(e => new { e.PartnerProfId, e.ProjectId }).HasName("PK__PP_Parti__4208DA2EE4ADC44A");

            entity.ToTable("PP_Participates");

            entity.Property(e => e.PartnerProfId).HasColumnName("partner_prof_id");
            entity.Property(e => e.ProjectId).HasColumnName("project_id");
            entity.Property(e => e.Role)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("role");

            entity.HasOne(d => d.PartnerProf).WithMany(p => p.PpParticipates)
                .HasForeignKey(d => d.PartnerProfId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__PP_Partic__partn__2DB1C7EE");

            entity.HasOne(d => d.Project).WithMany(p => p.PpParticipates)
                .HasForeignKey(d => d.ProjectId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__PP_Partic__proje__2EA5EC27");
        });

        modelBuilder.Entity<ProfessorVisit>(entity =>
        {
            entity.HasKey(e => e.VisitId).HasName("PK__Professo__375A75E14DA7781F");

            entity.ToTable("Professor_Visit");

            entity.Property(e => e.VisitId).HasColumnName("visit_id");
            entity.Property(e => e.AccommodationArr)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("accommodation_arr");
            entity.Property(e => e.AgreementId).HasColumnName("agreement_id");
            entity.Property(e => e.CoordinatorId).HasColumnName("coordinator_id");
            entity.Property(e => e.EndDate).HasColumnName("end_date");
            entity.Property(e => e.FollowUpReport)
                .HasMaxLength(1000)
                .IsUnicode(false)
                .HasColumnName("follow_up_report");
            entity.Property(e => e.HostFacultyId).HasColumnName("host_faculty_id");
            entity.Property(e => e.PartnerProfId).HasColumnName("partner_prof_id");
            entity.Property(e => e.Purpose)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("purpose");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.TravelArr)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("travel_arr");

            entity.HasOne(d => d.Agreement).WithMany(p => p.ProfessorVisits)
                .HasForeignKey(d => d.AgreementId)
                .HasConstraintName("FK__Professor__agree__16CE6296");

            entity.HasOne(d => d.Coordinator).WithMany(p => p.ProfessorVisits)
                .HasForeignKey(d => d.CoordinatorId)
                .HasConstraintName("FK__Professor__coord__15DA3E5D");

            entity.HasOne(d => d.HostFaculty).WithMany(p => p.ProfessorVisits)
                .HasForeignKey(d => d.HostFacultyId)
                .HasConstraintName("FK__Professor__host___14E61A24");

            entity.HasOne(d => d.PartnerProf).WithMany(p => p.ProfessorVisits)
                .HasForeignKey(d => d.PartnerProfId)
                .HasConstraintName("FK__Professor__partn__13F1F5EB");
        });

        modelBuilder.Entity<DbProgram>(entity =>
        {
            entity.HasKey(e => e.ProgramId).HasName("PK__Program__3A7890AC8FEAB522");

            entity.ToTable("Program");

            entity.Property(e => e.ProgramId).HasColumnName("program_id");
            entity.Property(e => e.DegreeLevel)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("degree_level");
            entity.Property(e => e.DeptId).HasColumnName("dept_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("name");
            entity.Property(e => e.TotalCreditHours).HasColumnName("total_credit_hours");

            entity.HasOne(d => d.Dept).WithMany(p => p.Programs)
                .HasForeignKey(d => d.DeptId)
                .HasConstraintName("FK__Program__dept_id__5441852A");

            entity.HasMany(d => d.Fields).WithMany(p => p.Programs)
                .UsingEntity<Dictionary<string, object>>(
                    "ProgramField",
                    r => r.HasOne<Field>().WithMany()
                        .HasForeignKey("FieldId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Program_F__field__114A936A"),
                    l => l.HasOne<DbProgram>().WithMany()
                        .HasForeignKey("ProgramId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Program_F__progr__10566F31"),
                    j =>
                    {
                        j.HasKey("ProgramId", "FieldId").HasName("PK__Program___CBC3FFEF937C7D83");
                        j.ToTable("Program_Field");
                        j.IndexerProperty<int>("ProgramId").HasColumnName("program_id");
                        j.IndexerProperty<int>("FieldId").HasColumnName("field_id");
                    });
        });

        modelBuilder.Entity<ProgramParticipation>(entity =>
        {
            entity.HasKey(e => e.PartId).HasName("PK__Program___A0E3FAB848046890");

            entity.ToTable("Program_Participation");

            entity.Property(e => e.PartId)
                .ValueGeneratedNever()
                .HasColumnName("part_id");
            entity.Property(e => e.PaymentStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("payment_status");
            entity.Property(e => e.TravelStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("travel_status");
            entity.Property(e => e.VisaStatus)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("visa_status");

            entity.HasOne(d => d.Part).WithOne(p => p.ProgramParticipation)
                .HasForeignKey<ProgramParticipation>(d => d.PartId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Program_P__part___0C50D423");
        });

        modelBuilder.Entity<ProjectDeadline>(entity =>
        {
            entity.HasKey(e => new { e.ProjectId, e.Deadline }).HasName("PK__Project___6E06E22EE4F75C90");

            entity.ToTable("Project_Deadline");

            entity.Property(e => e.ProjectId).HasColumnName("project_id");
            entity.Property(e => e.Deadline).HasColumnName("deadline");

            entity.HasOne(d => d.Project).WithMany(p => p.ProjectDeadlines)
                .HasForeignKey(d => d.ProjectId)
                .HasConstraintName("FK__Project_D__proje__2334397B");
        });

        modelBuilder.Entity<ResearchAgreement>(entity =>
        {
            entity.HasKey(e => e.AgreementId).HasName("PK__Research__A476FBDFC3D7101D");

            entity.ToTable("Research_Agreement");

            entity.Property(e => e.AgreementId)
                .ValueGeneratedNever()
                .HasColumnName("agreement_id");
            entity.Property(e => e.FundingFramework)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("funding_framework");
            entity.Property(e => e.IpTerms)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("ip_terms");

            entity.HasOne(d => d.Agreement).WithOne(p => p.ResearchAgreement)
                .HasForeignKey<ResearchAgreement>(d => d.AgreementId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Research___agree__3C34F16F");

            entity.HasMany(d => d.Areas).WithMany(p => p.Agreements)
                .UsingEntity<Dictionary<string, object>>(
                    "ResAgrArea",
                    r => r.HasOne<ResearchArea>().WithMany()
                        .HasForeignKey("AreaId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Res_Agr_A__area___40058253"),
                    l => l.HasOne<ResearchAgreement>().WithMany()
                        .HasForeignKey("AgreementId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Res_Agr_A__agree__3F115E1A"),
                    j =>
                    {
                        j.HasKey("AgreementId", "AreaId").HasName("PK__Res_Agr___0DF32D090D0EEA14");
                        j.ToTable("Res_Agr_Area");
                        j.IndexerProperty<int>("AgreementId").HasColumnName("agreement_id");
                        j.IndexerProperty<int>("AreaId").HasColumnName("area_id");
                    });
        });

        modelBuilder.Entity<ResearchArea>(entity =>
        {
            entity.HasKey(e => e.AreaId).HasName("PK__Research__985D6D6BBBDD51EA");

            entity.ToTable("Research_Area");

            entity.Property(e => e.AreaId).HasColumnName("area_id");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.FieldId).HasColumnName("field_id");
            entity.Property(e => e.Name)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("name");

            entity.HasOne(d => d.Field).WithMany(p => p.ResearchAreas)
                .HasForeignKey(d => d.FieldId)
                .HasConstraintName("FK__Research___field__0B91BA14");
        });

        modelBuilder.Entity<ResearchOutput>(entity =>
        {
            entity.HasKey(e => e.OutputId).HasName("PK__Research__806F743B984DAE7E");

            entity.ToTable("Research_Output");

            entity.Property(e => e.OutputId).HasColumnName("output_id");
            entity.Property(e => e.Date).HasColumnName("date");
            entity.Property(e => e.ProjectId).HasColumnName("project_id");
            entity.Property(e => e.Reference)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("reference");
            entity.Property(e => e.Status)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.Title)
                .HasMaxLength(200)
                .IsUnicode(false)
                .HasColumnName("title");
            entity.Property(e => e.Type)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("type");

            entity.HasOne(d => d.Project).WithMany(p => p.ResearchOutputs)
                .HasForeignKey(d => d.ProjectId)
                .HasConstraintName("FK__Research___proje__318258D2");
        });

        modelBuilder.Entity<ResearchProject>(entity =>
        {
            entity.HasKey(e => e.ProjectId).HasName("PK__Research__BC799E1FE2E7700E");

            entity.ToTable("Research_Project");

            entity.Property(e => e.ProjectId).HasColumnName("project_id");
            entity.Property(e => e.Description)
                .HasMaxLength(1000)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.EndDate).HasColumnName("end_date");
            entity.Property(e => e.ResAgreementId).HasColumnName("res_agreement_id");
            entity.Property(e => e.StartDate).HasColumnName("start_date");
            entity.Property(e => e.Status)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("status");
            entity.Property(e => e.Title)
                .HasMaxLength(200)
                .IsUnicode(false)
                .HasColumnName("title");

            entity.HasOne(d => d.ResAgreement).WithMany(p => p.ResearchProjects)
                .HasForeignKey(d => d.ResAgreementId)
                .HasConstraintName("FK__Research___res_a__2057CCD0");

            entity.HasMany(d => d.Areas).WithMany(p => p.Projects)
                .UsingEntity<Dictionary<string, object>>(
                    "ProjectArea",
                    r => r.HasOne<ResearchArea>().WithMany()
                        .HasForeignKey("AreaId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Project_A__area___2704CA5F"),
                    l => l.HasOne<ResearchProject>().WithMany()
                        .HasForeignKey("ProjectId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Project_A__proje__2610A626"),
                    j =>
                    {
                        j.HasKey("ProjectId", "AreaId").HasName("PK__Project___15FC48C9933A3797");
                        j.ToTable("Project_Area");
                        j.IndexerProperty<int>("ProjectId").HasColumnName("project_id");
                        j.IndexerProperty<int>("AreaId").HasColumnName("area_id");
                    });

            entity.HasMany(d => d.Funds).WithMany(p => p.Projects)
                .UsingEntity<Dictionary<string, object>>(
                    "ProjectTargetsFund",
                    r => r.HasOne<FundingOpportunity>().WithMany()
                        .HasForeignKey("FundId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Project_T__fund___382F5661"),
                    l => l.HasOne<ResearchProject>().WithMany()
                        .HasForeignKey("ProjectId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Project_T__proje__373B3228"),
                    j =>
                    {
                        j.HasKey("ProjectId", "FundId").HasName("PK__Project___F744BC2685A2B112");
                        j.ToTable("Project_Targets_Fund");
                        j.IndexerProperty<int>("ProjectId").HasColumnName("project_id");
                        j.IndexerProperty<int>("FundId").HasColumnName("fund_id");
                    });
        });

        modelBuilder.Entity<ShortProgram>(entity =>
        {
            entity.HasKey(e => e.OppId).HasName("PK__Short_Pr__29E3E8BC66BFAD9F");

            entity.ToTable("Short_Program");

            entity.Property(e => e.OppId)
                .ValueGeneratedNever()
                .HasColumnName("opp_id");
            entity.Property(e => e.Duration)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("duration");
            entity.Property(e => e.HostUniId).HasColumnName("host_uni_id");
            entity.Property(e => e.HostingArrangements)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("hosting_arrangements");
            entity.Property(e => e.Location)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("location");

            entity.HasOne(d => d.HostUni).WithMany(p => p.ShortPrograms)
                .HasForeignKey(d => d.HostUniId)
                .HasConstraintName("FK__Short_Pro__host___6AEFE058");

            entity.HasOne(d => d.Opp).WithOne(p => p.ShortProgram)
                .HasForeignKey<ShortProgram>(d => d.OppId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Short_Pro__opp_i__69FBBC1F");
        });

        modelBuilder.Entity<Skill>(entity =>
        {
            entity.HasKey(e => e.SkillId).HasName("PK__Skill__FBBA837933341C78");

            entity.ToTable("Skill");

            entity.Property(e => e.SkillId).HasColumnName("skill_id");
            entity.Property(e => e.Category)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("category");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Student>(entity =>
        {
            entity.HasKey(e => e.PersonId).HasName("PK__Student__543848DF76C9EA9E");

            entity.ToTable("Student");

            entity.HasIndex(e => e.StudentNo, "UQ__Student__2A332EC42AE6855F").IsUnique();

            entity.Property(e => e.PersonId)
                .ValueGeneratedNever()
                .HasColumnName("person_id");
            entity.Property(e => e.CurrentSemester).HasColumnName("current_semester");
            entity.Property(e => e.Cv)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("cv");
            entity.Property(e => e.Gpa)
                .HasColumnType("decimal(3, 2)")
                .HasColumnName("gpa");
            entity.Property(e => e.LanguageLevel)
                .HasMaxLength(30)
                .IsUnicode(false)
                .HasColumnName("language_level");
            entity.Property(e => e.ProgramId).HasColumnName("program_id");
            entity.Property(e => e.StudentNo)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("student_no");

            entity.HasOne(d => d.Person).WithOne(p => p.Student)
                .HasForeignKey<Student>(d => d.PersonId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Student__person___619B8048");

            entity.HasOne(d => d.Program).WithMany(p => p.Students)
                .HasForeignKey(d => d.ProgramId)
                .HasConstraintName("FK_Student_program_id");

            entity.HasMany(d => d.Courses).WithMany(p => p.Students)
                .UsingEntity<Dictionary<string, object>>(
                    "CompletedCourse",
                    r => r.HasOne<Course>().WithMany()
                        .HasForeignKey("CourseId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Completed__cours__151B244E"),
                    l => l.HasOne<Student>().WithMany()
                        .HasForeignKey("StudentId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Completed__stude__14270015"),
                    j =>
                    {
                        j.HasKey("StudentId", "CourseId").HasName("PK__Complete__D2C2E9E0CEBC325F");
                        j.ToTable("Completed_Course");
                        j.IndexerProperty<int>("StudentId").HasColumnName("student_id");
                        j.IndexerProperty<int>("CourseId").HasColumnName("course_id");
                    });

            entity.HasMany(d => d.Skills).WithMany(p => p.Students)
                .UsingEntity<Dictionary<string, object>>(
                    "StudentSkill",
                    r => r.HasOne<Skill>().WithMany()
                        .HasForeignKey("SkillId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Student_S__skill__18EBB532"),
                    l => l.HasOne<Student>().WithMany()
                        .HasForeignKey("StudentId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Student_S__stude__17F790F9"),
                    j =>
                    {
                        j.HasKey("StudentId", "SkillId").HasName("PK__Student___A588AEAD6622C3B4");
                        j.ToTable("Student_Skill");
                        j.IndexerProperty<int>("StudentId").HasColumnName("student_id");
                        j.IndexerProperty<int>("SkillId").HasColumnName("skill_id");
                    });
        });

        modelBuilder.Entity<StudentInterest>(entity =>
        {
            entity.HasKey(e => new { e.PersonId, e.Interest }).HasName("PK__Student___78B2F5DA9B6576B0");

            entity.ToTable("Student_Interest");

            entity.Property(e => e.PersonId).HasColumnName("person_id");
            entity.Property(e => e.Interest)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("interest");

            entity.HasOne(d => d.Person).WithMany(p => p.StudentInterests)
                .HasForeignKey(d => d.PersonId)
                .HasConstraintName("FK__Student_I__perso__656C112C");
        });

        modelBuilder.Entity<ThesisTopic>(entity =>
        {
            entity.HasKey(e => e.OppId).HasName("PK__Thesis_T__29E3E8BC036BB013");

            entity.ToTable("Thesis_Topic");

            entity.Property(e => e.OppId)
                .ValueGeneratedNever()
                .HasColumnName("opp_id");
            entity.Property(e => e.AccommodationInfo)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("accommodation_info");
            entity.Property(e => e.CoSupervisorId).HasColumnName("co_supervisor_id");
            entity.Property(e => e.ExpectedOutcomes)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("expected_outcomes");
            entity.Property(e => e.FundingInfo)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("funding_info");
            entity.Property(e => e.ProviderId).HasColumnName("provider_id");
            entity.Property(e => e.SupervisorId).HasColumnName("supervisor_id");
            entity.Property(e => e.TravelInfo)
                .HasMaxLength(300)
                .IsUnicode(false)
                .HasColumnName("travel_info");

            entity.HasOne(d => d.CoSupervisor).WithMany(p => p.ThesisTopics)
                .HasForeignKey(d => d.CoSupervisorId)
                .HasConstraintName("FK__Thesis_To__co_su__634EBE90");

            entity.HasOne(d => d.Opp).WithOne(p => p.ThesisTopic)
                .HasForeignKey<ThesisTopic>(d => d.OppId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Thesis_To__opp_i__607251E5");

            entity.HasOne(d => d.Provider).WithMany(p => p.ThesisTopics)
                .HasForeignKey(d => d.ProviderId)
                .HasConstraintName("FK__Thesis_To__provi__6166761E");

            entity.HasOne(d => d.Supervisor).WithMany(p => p.ThesisTopics)
                .HasForeignKey(d => d.SupervisorId)
                .HasConstraintName("FK__Thesis_To__super__625A9A57");

            entity.HasMany(d => d.Areas).WithMany(p => p.Opps)
                .UsingEntity<Dictionary<string, object>>(
                    "ThesisArea",
                    r => r.HasOne<ResearchArea>().WithMany()
                        .HasForeignKey("AreaId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Thesis_Ar__area___671F4F74"),
                    l => l.HasOne<ThesisTopic>().WithMany()
                        .HasForeignKey("OppId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK__Thesis_Ar__opp_i__662B2B3B"),
                    j =>
                    {
                        j.HasKey("OppId", "AreaId").HasName("PK__Thesis_A__80663E6A0D52206A");
                        j.ToTable("Thesis_Area");
                        j.IndexerProperty<int>("OppId").HasColumnName("opp_id");
                        j.IndexerProperty<int>("AreaId").HasColumnName("area_id");
                    });
        });

        modelBuilder.Entity<TopicProvider>(entity =>
        {
            entity.HasKey(e => e.PersonId).HasName("PK__Topic_Pr__543848DF25E9537D");

            entity.ToTable("Topic_Provider");

            entity.Property(e => e.PersonId)
                .ValueGeneratedNever()
                .HasColumnName("person_id");

            entity.HasOne(d => d.Person).WithOne(p => p.TopicProvider)
                .HasForeignKey<TopicProvider>(d => d.PersonId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK__Topic_Pro__perso__76969D2E");
        });

        modelBuilder.Entity<University>(entity =>
        {
            entity.HasKey(e => e.UniId).HasName("PK__Universi__5D928CDEDC334EC7");

            entity.ToTable("University");

            entity.Property(e => e.UniId).HasColumnName("uni_id");
            entity.Property(e => e.City)
                .HasMaxLength(60)
                .IsUnicode(false)
                .HasColumnName("city");
            entity.Property(e => e.Country)
                .HasMaxLength(60)
                .IsUnicode(false)
                .HasColumnName("country");
            entity.Property(e => e.Description)
                .HasMaxLength(500)
                .IsUnicode(false)
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(150)
                .IsUnicode(false)
                .HasColumnName("name");
        });

        modelBuilder.Entity<VisitOutcome>(entity =>
        {
            entity.HasKey(e => new { e.VisitId, e.Outcome }).HasName("PK__Visit_Ou__FD20F7E9BFFA8256");

            entity.ToTable("Visit_Outcome");

            entity.Property(e => e.VisitId).HasColumnName("visit_id");
            entity.Property(e => e.Outcome)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("outcome");

            entity.HasOne(d => d.Visit).WithMany(p => p.VisitOutcomes)
                .HasForeignKey(d => d.VisitId)
                .HasConstraintName("FK__Visit_Out__visit__19AACF41");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}

