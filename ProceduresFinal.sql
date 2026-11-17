USE GIU_Germany_Connect;
GO

CREATE FUNCTION ViewPersonInfo(
    @person_id int
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.person_id,
        P.full_name,
        P.email,
        P.phone,
        P.account_status,
        
        CASE
            WHEN S.person_id IS NOT NULL THEN 'Student'
            WHEN GA.person_id IS NOT NULL THEN 'GIU Academic'
            WHEN PP.person_id IS NOT NULL THEN 'Partner Professor'
            WHEN CR.person_id IS NOT NULL THEN 'Company Representative'
            WHEN I.person_id IS NOT NULL THEN 'Interviewer'
            WHEN TP.person_id IS NOT NULL THEN 'Topic Provider'
            ELSE 'Unknown'
        END AS person_role,

        S.student_no,
        S.current_semester,
        S.gpa,
        S.language_level,
        S.program_id,

        GA.academic_rank,
        GA.dept_id,

        PP.title,
        PP.pdept_id,

        CR.company_name,
        CR.sector,
        CR.position,
        CR.location,

        I.interviewer_id,
        I.role AS interviewer_role,

        TP.person_id AS topic_provider_id

    FROM Person P
    LEFT JOIN Student S
        ON P.person_id = S.person_id
    LEFT JOIN GIU_Academic GA
        ON P.person_id = GA.person_id
    LEFT JOIN Partner_Professor PP
        ON P.person_id = PP.person_id
    LEFT JOIN Company_Rep CR
        ON P.person_id = CR.person_id
    LEFT JOIN Interviewer I
        ON P.person_id = I.person_id
    LEFT JOIN Topic_Provider TP
        ON P.person_id = TP.person_id

    WHERE P.person_id = @person_id
);

GO

CREATE PROCEDURE AddStudent(@full_name varchar(150), @email varchar(150), @phone varchar(30), @student_no
varchar(20), @current_semester int, @gpa decimal(3,2), @language_level varchar(30), @cv
varchar(300), @program_id int)
AS
BEGIN
DECLARE @person_id int;
INSERT INTO PERSON(full_name, email, phone, account_status) VALUES (@full_name, @email, @phone, 'Active');
SET @person_id = (Select max(person_id) from Person);
INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
    VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);
    PRINT 'Student Created';
    end;

GO

CREATE PROCEDURE AddGIUAcademic(@full_name varchar(150), @email varchar(150), @phone varchar(30), @academic_rank varchar(50), @dept_id int)
AS
BEGIN
DECLARE @person_id int;
INSERT INTO PERSON(full_name, email, phone, account_status) VALUES (@full_name,@email,@phone,'Active');
SET @person_id = (Select max(person_id) from Person);
INSERT INTO GIU_Academic(person_id,academic_rank, dept_id) VALUES(@person_id,@academic_rank,@dept_id);
PRINT 'GIU ACADEMIC Created';
end;
GO

CREATE PROCEDURE AddPartnerProfessor(@full_name varchar(150), @email varchar(150), @phone varchar(30), @title varchar(50), @pdept_id int)
AS
BEGIN
  DECLARE @person_id int;  
  INSERT INTO PERSON(full_name, email, phone, account_status) VALUES (@full_name,@email,@phone,'Active');
  SET @person_id = (Select max(person_id) from Person);
  INSERT INTO Partner_Professor(person_id, title, pdept_id) VALUES(@person_id,@title,@pdept_id);
  PRINT 'Partner Professor. Created';
end;
GO

CREATE PROCEDURE AddCompanyRep(@full_name varchar(150),
@email varchar(150), @phone varchar(30), @company_name varchar(150), 
@sector varchar(100), @position varchar(100), @location varchar(100))
AS
BEGIN
 DECLARE @person_id int;  
  INSERT INTO PERSON(full_name, email, phone, account_status) VALUES (@full_name,@email,@phone,'Active');
  SET @person_id = (Select max(person_id) from Person);
  INSERT INTO Company_Rep(person_id, company_name, sector, position, location)
  VALUES(@person_id,@company_name,@sector,@position,@location);
  PRINT 'Company Rep. Created';
end;
GO


CREATE PROCEDURE UpdatePersonContact(@person_id int, @email varchar(150)
, @phone varchar(30)) 
AS
BEGIN
UPDATE Person
    SET email = @email, phone = @phone
    WHERE person_id = @person_id;
 PRINT 'Contact details updated successfully.'  
end;
GO

CREATE PROCEDURE UpdateAccountStatus(@person_id int, @account_status varchar(20))
AS
BEGIN
UPDATE Person SET account_status = @account_status where person_id = @person_id;
PRINT 'Account is '+@account_status;
end;
GO

CREATE PROCEDURE RegisterTopicProvider(@person_id int)
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Topic_Provider WHERE person_id = @person_id)
    BEGIN
        INSERT INTO Topic_Provider(person_id) VALUES (@person_id);
        PRINT 'User Registered';
    END
    ELSE
    BEGIN
        PRINT 'User Already Registered';
    END
end;
GO
CREATE PROCEDURE RegisterInterviewer(@person_id int, @role varchar(100))
AS
BEGIN


IF NOT EXISTS(SELECT 1 FROM Interviewer WHERE person_id = @person_id)
BEGIN
    INSERT INTO Interviewer(person_id,role) VALUES(@person_id,@role);
     PRINT 'Interviewer registered successfully';
END
ELSE
    BEGIN
        PRINT 'User is already registered as an interviewer';
    END
end;
GO
CREATE PROCEDURE AddFaculty(@name varchar(150), @description varchar(500))
AS
BEGIN
    Insert INTO Faculty(name,description) VALUES (@name,@description);
    PRINT 'Faculty Added';
END;
GO
CREATE PROCEDURE AddDepartment(@name varchar(150), @description varchar(500),
@faculty_id int)
AS
BEGIN
   
    INSERT INTO Department (name, description, faculty_id)
    VALUES (@name, @description, @faculty_id);
    PRINT 'Department Created';
end;
GO
CREATE PROCEDURE AddProgram
    @name varchar(150),
    @degree_level varchar(30),
    @total_credit_hours int,
    @description varchar(500),
    @dept_id int
AS
BEGIN
   
    INSERT INTO Program (name, degree_level, total_credit_hours, description, dept_id)
    VALUES (@name, @degree_level, @total_credit_hours, @description, @dept_id);
    PRINT 'Program Created';
END;
GO
CREATE PROCEDURE ClassifyProgram( @program_id int,@field_id int)
AS
BEGIN
    INSERT INTO Program_Field (program_id, field_id)
    VALUES (@program_id, @field_id);
    
    PRINT 'Program classified successfully.' ;
END;
GO

CREATE PROCEDURE AddCourse(@code varchar(20),
    @title varchar(150),
    @credit_hours int,
    @level int,
    @program_id int)
AS
BEGIN
    
    INSERT INTO Course (code, title, credit_hours, level, program_id)
    VALUES (@code, @title, @credit_hours, @level, @program_id);
    
   
    PRINT'Course added successfully.';
END;
GO

CREATE PROCEDURE AddPrerequisite(@course_id int,
    @prereq_course_id int)
AS
BEGIN
    INSERT INTO Prerequisite (course_id, prereq_course_id)
    VALUES (@course_id, @prereq_course_id);
    
    PRINT 'Prerequisite added successfully.';
END;
GO


CREATE PROCEDURE AddField(@name varchar(100),
    @description varchar(500))
AS
BEGIN
    
    INSERT INTO Field (name, description)
    VALUES (@name, @description);
    
   
    PRINT 'Field added successfully.';
END;
GO

CREATE PROCEDURE AddResearchArea (@name varchar(150),@description varchar(500),@field_id int)
AS
BEGIN
    
    INSERT INTO Research_Area (name, description, field_id)
    VALUES (@name, @description, @field_id);
    PRINT 'Research Area added successfully.';
END;
GO

CREATE PROCEDURE AddSkill(@name varchar(100),@category varchar(50),@description varchar(500))
AS
BEGIN
    
    INSERT INTO Skill (name, category, description)
    VALUES (@name, @category, @description);
    PRINT 'Skill added successfully.';
END;
GO


CREATE PROCEDURE AddPartnerUniversity
    (@name varchar(150),
    @country varchar(60),
    @city varchar(60),
    @description varchar(500),
    @partnership_status varchar(30),
    @contact_info varchar(300))
AS
BEGIN
    DECLARE @uni_id int;
    
    INSERT INTO University (name, country, city, description)
    VALUES (@name, @country, @city, @description);
    
    SET @uni_id = (select max(uni_id) from University);
    
    INSERT INTO Partner_University (uni_id, partnership_status, contact_info)
    VALUES (@uni_id, @partnership_status, @contact_info);
    
    PRINT 'Partner University added successfully.';
END;
GO

CREATE PROCEDURE AddPartnerDepartment
    (@name varchar(150),
    @description varchar(500),
    @partner_uni_id int)
AS
BEGIN
   
    INSERT INTO Partner_Department (name, description, partner_uni_id)
    VALUES (@name, @description, @partner_uni_id);
    
   PRINT 'Partner Department added successfully.' ;
END;
GO

CREATE PROCEDURE AddPartnerProgram
   ( @name varchar(150),
    @degree_level varchar(30),
    @description varchar(500),
    @pdept_id int,
    @field_id int)
AS
BEGIN
    DECLARE @pprog_id int;
    
    INSERT INTO Partner_Program (name, degree_level, description, pdept_id)
    VALUES (@name, @degree_level, @description, @pdept_id);
    
    SET @pprog_id = (SELECT max(pprog_id) from Partner_Program);
    
    INSERT INTO Partner_Program_Field (pprog_id, field_id)
    VALUES (@pprog_id, @field_id);
    
   PRINT 'Partner Program added and classified successfully.';
END;
GO

CREATE FUNCTION GetUserStatsByRole()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        RoleName AS Role, 
        COUNT(person_id) AS NumberOfPersons,
        SUM(CASE WHEN account_status = 'Active' THEN 1 
        ELSE 0 
        END) AS ActiveAccounts
    FROM (
        SELECT 'Student' AS RoleName, P.person_id, P.account_status FROM Person P INNER JOIN Student S ON P.person_id = S.person_id
        UNION ALL

        SELECT 'GIU Academic', P.person_id , P.account_status FROM Person P INNER JOIN GIU_Academic G ON P.person_id = G.person_id
        UNION ALL
        SELECT 'Partner Professor', P.person_id, P.account_status FROM Person P INNER JOIN Partner_Professor PP ON P.person_id = PP.person_id
        UNION ALL
        SELECT 'Company Representative' , P.person_id, P.account_status FROM Person P INNER JOIN Company_Rep CR ON P.person_id = CR.person_id
        UNION ALL
        SELECT 'Interviewer', P.person_id , P.account_status FROM Person P INNER JOIN Interviewer I ON P.person_id = I.person_id
        UNION ALL
        SELECT 'Topic Provider'  , P.person_id, P.account_status FROM Person P INNER JOIN Topic_Provider TP ON P.person_id = TP.person_id
    ) AS UserRoles
    GROUP BY RoleName
);
GO

CREATE PROCEDURE SendNotification
    (@recipient_id int,
    @message varchar(500),
    @category varchar(30),
    @urgency varchar(20))
AS
BEGIN
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES (@message, GETDATE(), @category, @urgency, 0, @recipient_id);
    
    PRINT 'Notification sent successfully.' ;
END;
GO

-- // 2. (GIU ACADEMIC)

CREATE PROCEDURE CreateMobilityAgreement (@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @exchange_terms varchar(500),
    @double_degree_terms varchar(500), @seat_quota int, @tuition_arrangement varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
    
    SET @agreement_id = (SELECT max(agreement_id) from Cooperation_Agreement);
    
    INSERT INTO Mobility_Agreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
    VALUES (@agreement_id, @exchange_terms, @double_degree_terms, @seat_quota, @tuition_arrangement);
    
   PRINT 'Mobility Agreement created successfully.';
END;
GO

CREATE PROCEDURE CreateResearchAgreement(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @ip_terms varchar(500), @funding_framework varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
    
    SET @agreement_id = (SELECT max(agreement_id) from Cooperation_Agreement);
    
    INSERT INTO Research_Agreement (agreement_id, ip_terms, funding_framework)
    VALUES (@agreement_id, @ip_terms, @funding_framework);
    
    PRINT 'Research Agreement created successfully.';
END;
GO
CREATE PROCEDURE CreateGeneralMoU(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @intent varchar(500), @collab_scope varchar(500), @renewal_terms varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
 
    SET @agreement_id = (SELECT max(agreement_id) from Cooperation_Agreement);
    INSERT INTO General_MoU (agreement_id, intent, collab_scope, renewal_terms)
    VALUES (@agreement_id, @intent, @collab_scope, @renewal_terms);
    
    PRINT 'General MoU created successfully.';
END;
GO

CREATE PROCEDURE AddAgreementProgram(@agreement_id int, @program_id int)
AS
BEGIN
    INSERT INTO Mob_Agr_Program (agreement_id, program_id)
     VALUES (@agreement_id, @program_id);
    PRINT 'Program added to agreement successfully.';
END;
GO

CREATE PROCEDURE AddAgreementSemester (@agreement_id int, @semester varchar(30))
AS
BEGIN
    INSERT INTO Mob_Agr_Semester (agreement_id, semester)
    VALUES (@agreement_id, @semester);
    PRINT 'Semester added to agreement successfully.';
END;
GO

CREATE PROCEDURE AddAgreementResearchArea(@agreement_id int,@area_id int)
AS
BEGIN
    INSERT INTO Res_Agr_Area (agreement_id, area_id)
    VALUES (@agreement_id, @area_id);
    PRINT 'Research area added to agreement successfully.';
END;
GO


CREATE PROCEDURE UpdateAgreementStatus(@agreement_id int,@status varchar(30))
AS
BEGIN
    UPDATE Cooperation_Agreement SET status = @status
    WHERE agreement_id = @agreement_id;
    PRINT 'Agreement status updated successfully.';
END;
GO

-- Check Before Submission
CREATE FUNCTION GetExpiringAgreements(@days_ahead int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        CA.title AS Agreement,
        U.name AS PartnerUniversity,
        CASE 
            WHEN MA.agreement_id IS NOT NULL THEN 'Mobility'
            WHEN RA.agreement_id IS NOT NULL THEN 'Research'
            WHEN GM.agreement_id IS NOT NULL THEN 'General MoU'
        END AS Type,
        CA.end_date AS EndDate,
        DATEDIFF(day, GETDATE(), CA.end_date) AS DaysRemaining
    FROM Cooperation_Agreement CA
    JOIN University U ON CA.partner_uni_id = U.uni_id
    LEFT JOIN Mobility_Agreement MA ON CA.agreement_id = MA.agreement_id
    LEFT JOIN Research_Agreement RA ON CA.agreement_id = RA.agreement_id
    LEFT JOIN General_MoU GM ON CA.agreement_id = GM.agreement_id
    WHERE DATEDIFF(day, GETDATE(), CA.end_date) BETWEEN 0 AND @days_ahead
);
GO

-- 9) View the complete cooperation history with a partner university
CREATE FUNCTION ViewPartnerHistory(@partner_uni_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        'Agreement' AS Type, CA.title AS Title, CA.start_date AS StartDate, CA.end_date AS EndDate, CA.status AS Status
    FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Opportunity', O.title, O.app_open_date, O.app_close_date, O.status
    FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Professor Visit', V.purpose, V.start_date, V.end_date, V.status
    FROM Professor_Visit V 
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PD.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Research Project', RP.title, RP.start_date, RP.end_date, RP.status
    FROM Research_Project RP 
    INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id
    INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
);
GO

CREATE FUNCTION GetAgreementSeatUsage(@agreement_id int)
RETURNS decimal(5,2)
AS
BEGIN
    DECLARE @quota int;
    DECLARE @used int;
    DECLARE @usage decimal(5,2);

    SELECT @quota = seat_quota 
    FROM Mobility_Agreement 
    WHERE agreement_id = @agreement_id;

    IF @quota IS NULL OR @quota = 0
        RETURN 0.00;

    SELECT @used = COUNT(A.app_id)
    FROM Opportunity O
    JOIN Application A ON O.opp_id = A.opp_id
    WHERE O.agreement_id = @agreement_id AND A.status = 'Accepted';

    SET @usage = (@used*100.00) / @quota;
    
    RETURN @usage;
END;
GO

CREATE PROCEDURE ScheduleProfessorVisit(@partner_prof_id int, @host_faculty_id int, @coordinator_id int, 
    @agreement_id int, @start_date date, @end_date date, 
    @purpose varchar(300), @travel_arr varchar(300), @accommodation_arr varchar(300))
AS
BEGIN
    INSERT INTO Professor_Visit (start_date, end_date, purpose, travel_arr, accommodation_arr, status, partner_prof_id, host_faculty_id, coordinator_id, agreement_id)
    VALUES (@start_date, @end_date, @purpose, @travel_arr, @accommodation_arr, 'Scheduled', @partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id);
    
    PRINT 'Visit scheduled successfully.';
END;
GO

CREATE PROCEDURE AddAgendaItem(@visit_id int, @activity_type varchar(30), @title varchar(200),
    @date_time datetime, @location varchar(100), @audience varchar(100))
AS
BEGIN
    DECLARE @seq_no int;
    SELECT @seq_no = ISNULL(MAX(seq_no), 0) + 1 FROM Agenda_Item WHERE visit_id = @visit_id;
    
    INSERT INTO Agenda_Item (visit_id, seq_no, activity_type, title, date_time, location, audience)
    VALUES (@visit_id, @seq_no, @activity_type, @title, @date_time, @location, @audience);
    
    PRINT 'Agenda item added successfully.';
END;
GO

CREATE PROCEDURE NotifyVisitAgenda(@visit_id int)
AS
BEGIN
    DECLARE @partner_prof_id int, @coordinator_id int;
    SELECT @partner_prof_id = partner_prof_id, @coordinator_id = coordinator_id
    FROM Professor_Visit
    WHERE visit_id = @visit_id;
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES ('Your visit agenda has been updated.', GETDATE(), 'Visit Agenda', 'Normal', 0, @partner_prof_id);
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES ('The visit agenda you are coordinating has been updated.', GETDATE(), 'Visit Agenda', 'Normal', 0, @coordinator_id);
    
    PRINT 'Notifications sent successfully.';
END;
GO

CREATE PROCEDURE UpdateVisitStatus(@visit_id int,
    @status varchar(30))
AS
BEGIN
    UPDATE Professor_Visit
    SET status = @status
    WHERE visit_id = @visit_id;
    PRINT 'Visit status updated successfully.';
END;
GO

CREATE PROCEDURE CompleteProfessorVisit
    @visit_id int,
    @follow_up_report varchar(1000)
AS
BEGIN
    UPDATE Professor_Visit
    SET status = 'Completed', follow_up_report = @follow_up_report
    WHERE visit_id = @visit_id;
    PRINT 'Visit completed successfully.';
END;
GO

CREATE PROCEDURE AddVisitOutcome(@visit_id int,@outcome varchar(200))
AS
BEGIN
    INSERT INTO Visit_Outcome (visit_id, outcome)
    VALUES (@visit_id, @outcome);
    PRINT 'Visit outcome added successfully.';
END;
GO

CREATE FUNCTION ViewVisitsInPeriod(@start_date date, @end_date date)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        P.full_name AS Professor,
        U.name AS University,
        F.name AS HostFaculty,
        V.start_date,
        V.end_date,
        V.status,
        (SELECT COUNT(*) FROM Agenda_Item AI WHERE AI.visit_id = V.visit_id) AS NumberOfAgendaItems
    FROM Professor_Visit V
    INNER JOIN Person P ON V.partner_prof_id = P.person_id
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    INNER JOIN University U ON PD.partner_uni_id = U.uni_id
    INNER JOIN Faculty F ON V.host_faculty_id = F.faculty_id
    WHERE V.start_date >= @start_date AND V.end_date <= @end_date
);
GO


CREATE FUNCTION GetFacultyDashboard(@faculty_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        (SELECT COUNT(S.person_id) FROM Student S INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS NumberOfStudents,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS NumberOfApplications,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id AND A.status = 'Accepted') AS AcceptedApplications,
        
        (SELECT COUNT(Part.part_id) FROM Participation Part INNER JOIN Application A ON Part.app_id = A.app_id INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id AND Part.status = 'Active') AS ActiveParticipations,
        
        (SELECT COUNT(V.visit_id) FROM Professor_Visit V WHERE V.host_faculty_id = @faculty_id) AS ProfessorVisits,
        
        (SELECT COUNT(DISTINCT RP.project_id) FROM Research_Project RP INNER JOIN GIU_Participates GP ON RP.project_id = GP.project_id INNER JOIN GIU_Academic GA ON GP.academic_id = GA.person_id INNER JOIN Department D ON GA.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS ResearchProjects
);
GO

CREATE FUNCTION GetPartnerDashboard()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        U.name AS PartnerUniversity,
        (SELECT COUNT(*) FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = PU.uni_id AND CA.status = 'Active') AS ActiveAgreements,
        
        (SELECT COUNT(*) FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS Opportunities,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Opportunity O ON A.opp_id = O.opp_id INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id AND A.status = 'Accepted') AS AcceptedStudents,
        
        (SELECT COUNT(*) FROM Professor_Visit V INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id WHERE PD.partner_uni_id = PU.uni_id) AS Visits,
        
        (SELECT COUNT(*) FROM Research_Project RP INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS ResearchProjects
    FROM Partner_University PU
   INNER JOIN University U ON PU.uni_id = U.uni_id
);
GO

CREATE FUNCTION GetTopPartners(@top_n int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (@top_n)
        U.name AS PartnerUniversity,
        COUNT(A.app_id) AS AcceptedStudents
    FROM Partner_University PU
    INNER JOIN University U ON PU.uni_id = U.uni_id
    INNER JOIN Cooperation_Agreement CA ON PU.uni_id = CA.partner_uni_id
    INNER JOIN Opportunity O ON CA.agreement_id = O.agreement_id
    INNER JOIN Application A ON O.opp_id = A.opp_id
    WHERE A.status = 'Accepted'
    GROUP BY U.name
    ORDER BY AcceptedStudents DESC
);
GO

CREATE FUNCTION RankPartnersByActivity()
RETURNS TABLE
AS
RETURN
(
    SELECT
        U.name AS PartnerUniversity,

        (
            (SELECT COUNT(*)
             FROM Cooperation_Agreement CA
             WHERE CA.partner_uni_id = PU.uni_id)

            +

            (SELECT COUNT(*)
             FROM Opportunity O
             INNER JOIN Cooperation_Agreement CA
                ON O.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)

            +

            (SELECT COUNT(*)
             FROM Professor_Visit V
             INNER JOIN Partner_Professor PP
                ON V.partner_prof_id = PP.person_id
             INNER JOIN Partner_Department PD
                ON PP.pdept_id = PD.pdept_id
             WHERE PD.partner_uni_id = PU.uni_id)

            +

            (SELECT COUNT(*)
             FROM Research_Project RP
             INNER JOIN Research_Agreement RA
                ON RP.res_agreement_id = RA.agreement_id
             INNER JOIN Cooperation_Agreement CA
                ON RA.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)

        ) AS TotalActivities,

        RANK() OVER (
            ORDER BY
            (
                (SELECT COUNT(*)
                 FROM Cooperation_Agreement CA
                 WHERE CA.partner_uni_id = PU.uni_id)

                +

                (SELECT COUNT(*)
                 FROM Opportunity O
                 INNER JOIN Cooperation_Agreement CA
                    ON O.agreement_id = CA.agreement_id
                 WHERE CA.partner_uni_id = PU.uni_id)

                +

                (SELECT COUNT(*)
                 FROM Professor_Visit V
                 INNER JOIN Partner_Professor PP
                    ON V.partner_prof_id = PP.person_id
                 INNER JOIN Partner_Department PD
                    ON PP.pdept_id = PD.pdept_id
                 WHERE PD.partner_uni_id = PU.uni_id)

                +

                (SELECT COUNT(*)
                 FROM Research_Project RP
                 INNER JOIN Research_Agreement RA
                    ON RP.res_agreement_id = RA.agreement_id
                 INNER JOIN Cooperation_Agreement CA
                    ON RA.agreement_id = CA.agreement_id
                 WHERE CA.partner_uni_id = PU.uni_id)
            ) DESC
        ) AS ActivityRank

    FROM Partner_University PU
    INNER JOIN University U
        ON PU.uni_id = U.uni_id
);
GO



CREATE FUNCTION GetMobilityTrend()
RETURNS TABLE
AS
RETURN
(
    SELECT
        Y1.MobilityYear AS [Year],
        Y1.MobilitiesCount AS NumberOfMobilities,

        ISNULL(
            Y1.MobilitiesCount - Y2.MobilitiesCount,
            Y1.MobilitiesCount
        ) AS ChangeFromPreviousYear

    FROM
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y1

    LEFT JOIN
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y2
        ON Y1.MobilityYear = Y2.MobilityYear + 1
);
GO


-- 3. (GIU Academic)
CREATE PROCEDURE CreateShortProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @duration VARCHAR(50),
    @location VARCHAR(100),
    @hosting_arrangements VARCHAR(300),
    @host_uni_id INT
AS
BEGIN
    INSERT INTO Opportunity (title, description, type, app_open_date, app_close_date, capacity, location_mode, agreement_id)
    VALUES (@title, @description, 'Short Program', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);
    
    DECLARE @new_opp_id INT;
    SELECT @new_opp_id = MAX(opp_id) FROM Opportunity;
    
    INSERT INTO Short_Program (opp_id, duration, location, hosting_arrangements, host_uni_id)
    VALUES (@new_opp_id, @duration, @location, @hosting_arrangements, @host_uni_id);
    
    SELECT @new_opp_id AS opp_id;
END;
GO

CREATE PROCEDURE CreateMobilityProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @mobility_type VARCHAR(50),
    @duration VARCHAR(50),
    @sending_uni_id INT,
    @host_uni_id INT
AS
BEGIN
    INSERT INTO Opportunity (title, description, type, app_open_date, app_close_date, capacity, location_mode, agreement_id)
    VALUES (@title, @description, 'Mobility Program', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);
    
    DECLARE @new_opp_id INT;
    SELECT @new_opp_id = MAX(opp_id) FROM Opportunity;
    
    INSERT INTO Mobility_Program (opp_id, mobility_type, duration, sending_uni_id, host_uni_id)
    VALUES (@new_opp_id, @mobility_type, @duration, @sending_uni_id, @host_uni_id);
    
    SELECT @new_opp_id AS opp_id;
END;
GO

CREATE PROCEDURE AddOpportunityField
    @opp_id INT,
    @field_id INT
AS
BEGIN
    INSERT INTO Opp_Field (opp_id, field_id)
    VALUES (@opp_id, @field_id);
    
    SELECT 'Confirmation: Field added successfully' AS Message;
END;
GO

CREATE PROCEDURE AddEligibleProgram
    @opp_id INT,
    @program_id INT
AS
BEGIN
    INSERT INTO Opp_Eligible_Program (opp_id, program_id)
    VALUES (@opp_id, @program_id);
    
    SELECT 'Confirmation: Eligible program added successfully' AS Message;
END;
GO
CREATE PROCEDURE AddOpportunityPrerequisite
    @opp_id INT,
    @course_id INT

AS
BEGIN
    INSERT INTO Opp_Prereq_Course (opp_id, course_id)
    VALUES (@opp_id, @course_id);
    

    SELECT 'Prerequisite course added successfully' AS Message;
END;
GO

CREATE PROCEDURE AddRequiredSkill
    @opp_id INT,
    @skill_id INT
AS
BEGIN

    INSERT  INTO Opp_Skill  (opp_id, skill_id)
    VALUES (@opp_id, @skill_id) ;
    
    SELECT ' Required skill added successfully' AS Message;
END;
GO

CREATE PROCEDURE  AddLanguageRequirement
    @opp_id INT,
    @language_req VARCHAR(50)
AS
BEGIN
     INSERT INTO  Opp_Language_Req (opp_id,  language_req)
      VALUES (@opp_id, @language_req);
    
    SELECT 'Language requirement added successfully' AS Message ;

END;
GO

CREATE PROCEDURE  AddRelevantDate
     @opp_id INT, 
    @relevant_date DATE
AS
BEGIN
    INSERT  INTO Opp_Relevant_Date    (opp_id, relevant_date)
    VALUES (@opp_id, @relevant_date);
    
    SELECT 'Relevant date added successfully' AS Message;
END;
GO

CREATE PROCEDURE UpdateOpportunityStatus
    @opp_id   INT ,
    @status  VARCHAR(30)
AS
BEGIN
       UPDATE Opportunity
      SET status= @status
    WHERE opp_id = @opp_id;
    
    SELECT 'Opportunity status updated successfully' AS Message;
END;
GO
CREATE FUNCTION ViewOpportunityApplications (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        a.app_id AS application,
        p.full_name AS student_name,
        prog.name AS program,
        s.gpa,
        a.app_date AS application_date,
        a.status,
        (SELECT COUNT(*) FROM Application_Document d WHERE d.app_id = a.app_id) AS uploaded_documents
    FROM Application a
    INNER JOIN Student s ON a.student_id = s.person_id
    INNER JOIN Person p ON s.person_id = p.person_id
    INNER JOIN Program prog ON s.program_id = prog.program_id
    WHERE a.opp_id = @opp_id
);
GO

CREATE PROCEDURE ScheduleInterview
    @app_id INT,
    @date DATE,
    @time TIME,
    @location_mode VARCHAR(30)
AS
BEGIN
    INSERT INTO Interview (app_id, date, time, location_mode)
    VALUES (@app_id, @date, @time, @location_mode);
    
    DECLARE @new_interview_id INT;
    SELECT @new_interview_id = MAX(interview_id) FROM Interview;
    
    SELECT @new_interview_id AS interview_id;
END;
GO

CREATE PROCEDURE AssignInterviewer
    @interview_id INT,
    @interviewer_id INT
AS
BEGIN
    INSERT INTO Conducts_Interview (interviewer_id, interview_id)
    VALUES (@interviewer_id, @interview_id);
    
    SELECT 'Interviewer assigned successfully' AS Message;
END;
GO

CREATE PROCEDURE DecideApplication
    @app_id INT,
    @status VARCHAR(20)
AS
BEGIN
    UPDATE Application
    SET status = @status, decision_date = CURRENT_TIMESTAMP
    WHERE app_id = @app_id;
    
    SELECT 'Application decision recorded successfully' AS Message;
  END;
GO

CREATE   FUNCTION GetRemainingCapacity (@opp_id INT)
RETURNS  INT
AS
BEGIN
      DECLARE @capacity INT;
     DECLARE @accepted  INT ;
    
    SELECT @capacity = capacity  FROM Opportunity WHERE opp_id   = @opp_id;
    
    SELECT @accepted = COUNT(*) FROM Application 
    WHERE opp_id = @opp_id AND status = 'Accepted';
    
    RETURN @capacity - @accepted;
END;
GO
CREATE PROCEDURE CreateParticipation
    @app_id INT,
    @start_date DATE,
    @end_date DATE
AS
BEGIN
    INSERT INTO Participation (app_id, start_date, end_date, status)
    VALUES (@app_id, @start_date, @end_date, 'Active');
    
    DECLARE @new_part_id INT;
    SELECT @new_part_id = MAX(part_id) FROM Participation;
    
    SELECT @new_part_id AS part_id;
END;
GO

CREATE PROCEDURE UpdateMobilityStatus
    @part_id INT,
    @pre_travel_status VARCHAR(50),
    @during_status VARCHAR(50),
    @post_status VARCHAR(50),
    @final_outcome VARCHAR(300)
AS
BEGIN
    UPDATE Mobility
    SET pre_travel_status = @pre_travel_status,
        during_status = @during_status,
        post_status = @post_status,
        final_outcome = @final_outcome
    WHERE part_id = @part_id;
    
    SELECT 'Mobility status updated successfully' AS Message;
END;
GO

CREATE PROCEDURE UpdateProgramParticipation
    @part_id INT,
    @payment_status VARCHAR(30),
    @visa_status VARCHAR(30),
    @travel_status VARCHAR(30)
AS
BEGIN
    UPDATE Program_Participation
    SET payment_status = @payment_status,
        visa_status = @visa_status,
        travel_status = @travel_status
    WHERE part_id = @part_id;
    
    SELECT 'Program participation updated successfully' AS Message;
END;
GO

CREATE PROCEDURE RecordCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @host_credits DECIMAL(4,1),
    @transferred_credits DECIMAL(4,1),
    @giu_course_id INT
AS
BEGIN
    INSERT INTO Course_Equivalency (part_id, host_course_title, host_credits, transferred_credits, giu_course_id, approval_status)
    VALUES (@part_id, @host_course_title, @host_credits, @transferred_credits, @giu_course_id, 'Pending');
    
    SELECT 'Course equivalency recorded successfully' AS Message;
END;
GO

CREATE PROCEDURE DecideCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @approval_status VARCHAR(30)
AS
BEGIN
    UPDATE Course_Equivalency
    SET approval_status = @approval_status
    WHERE part_id = @part_id AND host_course_title = @host_course_title;
    
    SELECT 'Course equivalency decision recorded successfully' AS Message;
END;
GO
CREATE FUNCTION GetTransferredCredits (@part_id INT)
RETURNS DECIMAL(5,1)
AS
BEGIN
    DECLARE @total DECIMAL(5,1);
    
    SELECT @total = SUM(transferred_credits)
    FROM Course_Equivalency
    WHERE part_id = @part_id AND approval_status = 'Approved';
    
    IF @total IS NULL
        SET @total = 0;
        
    RETURN @total;
END;
GO

CREATE PROCEDURE LinkFundingToMobility
    @fund_id INT,
    @part_id INT
AS
BEGIN
    INSERT INTO Fund_Supports_Mobility (fund_id, part_id)
    VALUES (@fund_id, @part_id);
    
    SELECT 'Funding linked to mobility successfully' AS Message;
END;
GO

CREATE FUNCTION GetOpportunityFillRates ()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        o.opp_id AS opportunity,
        o.type,
        o.capacity,
        (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_applications,
        ((SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') * 100.0 / NULLIF(o.capacity, 0)) AS fill_percentage
    FROM Opportunity o
    WHERE o.status = 'Open'
);
GO

CREATE FUNCTION GetApplicationStatsByType ()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        o.type AS opportunity_type,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Pending') AS pending_applications,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Accepted') AS accepted_applications,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Rejected') AS rejected_applications
    FROM Opportunity o
    GROUP BY o.type
);
GO

CREATE PROCEDURE NotifyUpcomingDeadlines
    @days_ahead INT
AS
BEGIN
    DECLARE @count INT;
    
    SELECT @count = COUNT(s.person_id)
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open';

    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    SELECT 
        'Opportunity closing soon', 
        CURRENT_TIMESTAMP, 
        'Reminder', 
        'High', 
        0, 
        s.person_id
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open';
      
    SELECT CAST(@count AS VARCHAR(20)) + ' notifications sent' AS Message;
END;
GO 

CREATE PROCEDURE DeclareResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    INSERT INTO GIUAcademic_ResearchArea (personID, researchAreaID)
    VALUES (@academic_id,@area_id)
    PRINT 'Research interest declared successfully.';
END;
GO

CREATE PROCEDURE RemoveResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    DELETE FROM GIUAcademic_ResearchArea
    WHERE personID = @academic_id AND researchAreaID = @area_id;
    PRINT 'Research interest removed successfully.';

END;
GO

CREATE FUNCTION ViewSupervisedTopics (@supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS Topic,P.full_name AS Co_Supervisor, O.capacity AS Capacity,
    (SELECT COUNT(applicationID) FROM Application A WHERE A.opportunityID = O.opportunityID) AS NumberOfApplications,
    (SELECT COUNT(applicationID) FROM Application A WHERE A.opportunityID = O.opportunityID AND A.status = 'Accepted') AS AcceptedStudents

    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opportunityID = O.opportunityID
    LEFT JOIN Person P ON TT.coSupervisorID = P.personID
    WHERE TT.supervisorID = @supervisor_id
);
GO


CREATE FUNCTION FindPartnerCollaborators (@academic_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS PartnerProfessor, U.name AS PartnerUniversity, COUNT(GI.researchAreaID) AS SharedResearchAreas
    FROM GIUAcademic_ResearchArea GI
    INNER JOIN PartnerProfessor_ResearchArea PPI ON GI.researchAreaID = PPI.researchAreaID
    INNER JOIN Partner_Professor PP ON PPI.personID = PP.personID
    INNER JOIN Person P ON PP.personID = P.personID
    INNER JOIN Partner_Department PD ON PP.partnerDepartmentID = PD.partnerDepartmentID
    INNER JOIN University U ON PD.universityID = U.universityID
    WHERE GI.personID = @academic_id
    GROUP BY PP.personID, P.full_name, U.name
);
GO

CREATE FUNCTION FindCoSupervisors (@opp_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS PartnerProfessor, COUNT(TA.researchAreaID) AS SharedAreasCount
    FROM ThesisTopic_ResearchArea TA
    INNER JOIN PartnerProfessor_ResearchArea PPI on TA.researchAreaID = PPI.researchAreaID
    INNER JOIN Partner_Professor PP ON PPI.personID = PP.personID
    INNER JOIN Person P ON PP.personID = P.personID
    WHERE TA.opportunityID = @opp_id
    GROUP BY PP.personID, P.full_name
    ORDER BY SharedAreasCount DESC
);
GO


CREATE FUNCTION ViewTopicApplicants (@opp_id int)
RETURNS TABLE
AS
RETURN (
    SELECT P.full_name AS Applicant, PR.name AS Program, S.GPA AS GPA, S.language_level AS LanguageLevel, A.status AS ApplicationStatus,
    (SELECT COUNT(OS.skillID) FROM Opportunity_Skill OS INNER JOIN Student_Skill SS ON OS.skillID = SS.skillID
    WHERE OS.opportunityID = @opp_id AND SS.personID = S.personID) AS MatchedSkills

    FROM Person P
    INNER JOIN Student S ON P.personID = S.personID
    INNER JOIN Application A ON A.personID = S.personID
    INNER JOIN Program PR ON PR.programID = S.programID
    WHERE A.opportunityID = @opp_id
);
GO


CREATE FUNCTION CheckEligibility (@student_id int, @opp_id int)
RETURNS bit
AS
BEGIN
    DECLARE @is_eligible bit = 1;
    DECLARE @student_program int;
    SELECT @student_program = programID FROM Student WHERE personID = @student_id;

    IF NOT EXISTS (
    SELECT 1 FROM Opportunity_Program
    WHERE opportunityID = @opp_id AND programID = @student_program
    )
    BEGIN
        SET @is_eligible = 0;
    END

    IF EXISTS (
    SELECT courseID FROM Opportunity_Course WHERE opportunityID = @opp_id
    EXCEPT
    SELECT courseID FROM Student_Course WHERE personID = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END


    IF EXISTS (
    SELECT skillID FROM Opportunity_Skill WHERE opportunityID = @opp_id
    EXCEPT
    SELECT skillID FROM Student_Skill WHERE personID = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END

    RETURN @is_eligible;

END;
GO


CREATE PROCEDURE EvaluateInterview
    @interview_id int,
    @outcome varchar(50),
    @notes varchar(500)
AS
BEGIN
    UPDATE Interview
    SET outcome = @outcome,notes = @notes
    WHERE interviewID = @interview_id;
    PRINT 'Interview evaluated and updated successfully.';
END;
GO


CREATE PROCEDURE CreateResearchProject
(@title varchar(200), @description varchar(1000), @start_date date, @end_date date,
@res_agreement_id int, @academic_id int)

AS
BEGIN

    INSERT INTO Research_Project (title,description,start_date,end_date, agreementID,status)
    VALUES (@title, @description, @start_date, @end_date,@res_agreement_id,'Active')

    DECLARE @new_project_id INT;
    SET @new_project_id = SCOPE_IDENTITY();

    INSERT INTO ResearchProject_GIUAcademic (projectID, personID, role)
    VALUES (@new_project_id, @academic_id, 'Principal Investigator')

    PRINT 'Project created successfully with ID: ' + CAST(@new_project_id AS varchar(10));
END;
GO


CREATE PROCEDURE AddProjectArea
    @project_id int,
    @area_id int

AS
BEGIN
    INSERT INTO ResearchProject_ResearchArea (projectID, researchAreaID)
    VALUES (@project_id,@area_id)

    PRINT 'Research Area is Added Successfully';

END;
GO

CREATE PROCEDURE AddGIUParticipant
     @academic_id int,
     @project_id int,
     @role varchar(50)
AS
BEGIN
    INSERT INTO ResearchProject_GIUAcademic (personID, projectID, role)
    VALUES (@academic_id,@project_id,@role)

    PRINT 'GIU Participant is Added Successfully';

END;
GO


CREATE PROCEDURE AddProjectDeadline
    @project_id int,
    @deadline date

AS
BEGIN

    INSERT INTO ResearchProject_key_deadlines (projectID, key_deadline)
    VALUES (@project_id, @deadline)

    PRINT 'Project Deadline is Added Successfully';

END;
GO


CREATE PROCEDURE RecordResearchOutput
    @project_id int,
    @type varchar(30),
    @title varchar(200),
    @date date,
    @reference varchar(200),
    @status varchar(30)

AS
BEGIN

    INSERT INTO Research_Output (projectID, output_type, title, [date], reference_identifier, [status])
    VALUES (@project_id, @type, @title, @date, @reference, @status)

    DECLARE @new_output_id INT;
    SET @new_output_id = SCOPE_IDENTITY();

    PRINT 'Research Output Recorded successfully with output_id: ' + CAST(@new_output_id AS VARCHAR(10));
END;
GO


CREATE PROCEDURE LinkProjectToFunding
    @project_id int,
    @fund_id int

AS
BEGIN

    INSERT INTO ResearchProject_FundingOpportunity (projectID,fundingID)
    VALUES (@project_id, @fund_id)

    PRINT 'Project is linked to Funding Successfully';

END;
GO


CREATE FUNCTION ViewProjectOutputs (@project_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
    outputID,output_type,title,[date],reference_identifier,[status],projectID
    FROM Research_Output
    WHERE projectID = @project_id
    ORDER BY [date]
    
);
GO

CREATE FUNCTION GetMyProjectDeadlines (@academic_id int, @days_ahead int)
RETURNS TABLE
AS
RETURN
(
   SELECT R.title AS project,
   P.key_deadline as deadline,
   DATEDIFF(day, GETDATE(), P.key_deadline) AS days_remaining

   FROM Research_Project R
   INNER JOIN ResearchProject_GIUAcademic G ON R.projectID = G.projectID
   INNER JOIN ResearchProject_key_deadlines P ON P.projectID = G.projectID
   WHERE G.personID = @academic_id
   AND DATEDIFF(day, GETDATE(), P.key_deadline) BETWEEN 0 AND @days_ahead
);
GO


CREATE FUNCTION ViewMyCoordinatedVisits (@coordinator_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS visiting_professor,
    PV.start_date,
    PV.end_date,
    PV.[status] as [Status],
    (SELECT COUNT(sequence_number) FROM Agenda_Item WHERE visitID = PV.visitID) AS NumberOfAgendaItems

    FROM Person P
    INNER JOIN Professor_Visit PV ON PV.partnerProfessorID = P.personID
    WHERE PV.coordinatorID = @coordinator_id
);
GO



CREATE PROCEDURE DeclarePartnerInterest
    @partner_prof_id int, @area_id int
AS
BEGIN
    INSERT INTO PartnerProfessor_ResearchArea (personID, researchAreaID)
    VALUES (@partner_prof_id, @area_id);

    PRINT 'Research interest declared successfully.';
END;
GO

CREATE FUNCTION FindGIUCollaborators (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.full_name AS GIUAcademic,
        D.[name] AS Department,
        COUNT(GA_RA.researchAreaID) AS SharedResearchAreas
    FROM PartnerProfessor_ResearchArea PP_RA
    INNER JOIN GIUAcademic_ResearchArea GA_RA ON PP_RA.researchAreaID = GA_RA.researchAreaID
    INNER JOIN GIU_Academic GA ON GA_RA.personID = GA.personID
    INNER JOIN Person P ON GA.personID = P.personID
    INNER JOIN Department D ON GA.departmentID = D.departmentID
    WHERE PP_RA.personID = @partner_prof_id
    GROUP BY GA.personID, P.full_name, D.name
);
GO

CREATE PROCEDURE AcceptCoSupervision
    @opp_id int, @co_supervisor_id int
AS
BEGIN
    UPDATE Thesis_Topic
    SET coSupervisorID = @co_supervisor_id
    WHERE opportunityID = @opp_id;
    PRINT 'Accepted co-supervision successfully.';
END;
GO

CREATE FUNCTION ViewCoSupervisedTopics (@co_supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS topic, P1.full_name AS GIU_supervisor, P2.full_name AS accepted_student
    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opportunityID = O.opportunityID
    INNER JOIN Person P1 ON TT.supervisorID = P1.personID
    LEFT JOIN Application A ON TT.opportunityID = A.opportunityID AND A.[status] = 'Accepted'
    LEFT JOIN Person P2 ON A.personID = P2.personID
    WHERE TT.coSupervisorID = @co_supervisor_id
);
GO

CREATE PROCEDURE RequestVisit
    @partner_prof_id int,
    @agreement_id int,
    @host_faculty_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300)
AS
BEGIN
    DECLARE @coord_id INT
    SELECT @coord_id = coordinatorID
    FROM Cooperation_Agreement
    WHERE agreementID = @agreement_id

    INSERT INTO Professor_Visit (start_date, end_date, status, purpose, facultyID, coordinatorID, partnerProfessorID, agreementID)
    VALUES (@start_date, @end_date, 'Pending', @purpose, @host_faculty_id, @coord_id, @partner_prof_id, @agreement_id);

    DECLARE @new_visit_id INT;
    SET @new_visit_id = SCOPE_IDENTITY();

    PRINT 'Visit requested successfully with Visit ID: ' + CAST(@new_visit_id AS VARCHAR(10));

END;
GO

CREATE FUNCTION ViewVisitAgenda (@visit_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT *
    FROM Agenda_Item
    WHERE visitID = @visit_id
    ORDER BY sequence_number
    
);
GO

CREATE PROCEDURE JoinResearchProject
    @partner_prof_id int, @project_id int, @role varchar(50)
AS
BEGIN
    INSERT INTO ResearchProject_PartnerProfessor (projectID, personID, role)
    VALUES (@project_id, @partner_prof_id, @role);
    PRINT 'Joined research project successfully.';
END;
GO


CREATE FUNCTION ViewMyResearchProjects (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT RP.title AS project, RP_PP.[role] AS my_role, RP.[status] AS project_status, RA.[name] AS research_area,
    (SELECT COUNT(outputID) FROM Research_Output WHERE projectID = RP.projectID) AS number_of_outputs

    FROM Research_Project RP
    INNER JOIN ResearchProject_PartnerProfessor RP_PP ON RP.projectID = RP_PP.projectID
    LEFT JOIN ResearchProject_ResearchArea RP_RA ON RP.projectID = RP_RA.projectID
    LEFT JOIN Research_Area RA ON RP_RA.researchAreaID = RA.researchAreaID
    WHERE RP_PP.personID = @partner_prof_id
);
GO


CREATE FUNCTION ViewMyUniversityPrograms(@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT PD2.[name] AS department, PP.[name] AS program, PP.degree_level AS degree_level, F.name AS fields
    FROM Partner_Professor PProf
    INNER JOIN Partner_Department PD ON PProf.partnerDepartmentID = PD.partnerDepartmentID
    INNER JOIN Partner_Department PD2 ON PD.universityID = PD2.universityID
    INNER JOIN Partner_Program PP ON PD2.partnerDepartmentID = PP.partnerDepartmentID
    LEFT JOIN PartnerProgram_Field PPF ON PP.partnerProgramID = PPF.partnerProgramID
    LEFT JOIN Field F ON PPF.fieldID = F.fieldID
    WHERE PProf.personID = @partner_prof_id
);
GO


CREATE PROCEDURE UpdateCompanyProfile
    @person_id int,
    @company_name varchar(150),
    @sector varchar(100),
    @position varchar(100),
    @location varchar(100)

AS
BEGIN
    UPDATE Company_Representative
    SET company_name = @company_name, sector = @sector, position = @position, location = @location
    WHERE personID = @person_id

    PRINT 'Company Details are Updated Successfully.';
END;
GO

CREATE PROCEDURE OfferPlacement
    @opp_id int,
    @offered_by_rep_id int

AS
BEGIN
    INSERT INTO Industry_Placement (opportunityID, offeredByRepID)
    VALUES (@opp_id, @offered_by_rep_id)

    PRINT 'Existing Opportunity is offered Successfully';
END;
GO


CREATE FUNCTION ViewMyPlacements (@offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS opportunity, O.[status] AS [Status], O.capacity AS Capacity,
    (SELECT COUNT(applicationID) FROM Application WHERE opportunityID = IP.opportunityID) AS applications,
    (SELECT COUNT(applicationID) FROM Application WHERE opportunityID = IP.opportunityID AND [status] = 'Accepted') AS accepted_students

    FROM Industry_Placement IP INNER JOIN Opportunity O ON IP.opportunityID = O.opportunityID

    WHERE IP.offeredByRepID = @offered_by_rep_id
);
GO


CREATE FUNCTION ViewPlacementApplicants (@opp_id int, @offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS applicant, Pr.[name] AS program, S.GPA, Sk.[name] AS skill, A.[status] AS application_status
    FROM Application A
    INNER JOIN Industry_Placement IP ON A.opportunityID = IP.opportunityID
    INNER JOIN Student S ON A.personID = S.personID
    INNER JOIN Person P ON S.personID = P.personID
    INNER JOIN Program Pr ON S.programID = Pr.programID
    LEFT JOIN Student_Skill SS ON S.personID = SS.personID
    LEFT JOIN Skill Sk ON SS.skillID = Sk.skillID
    WHERE A.opportunityID = @opp_id AND IP.offeredByRepID = @offered_by_rep_id
);
GO

CREATE FUNCTION GetSkillMatch (@student_id int, @opp_id int)
RETURNS decimal(5,2)
AS
BEGIN

    DECLARE @TotalRequired DECIMAL(5,2);
    DECLARE @StudentHas DECIMAL(5,2);
    DECLARE @MatchPercentage DECIMAL(5,2);

    SELECT @TotalRequired = COUNT(skillID)
    FROM Opportunity_Skill
    WHERE opportunityID = @opp_id;

    SELECT @StudentHas = COUNT(OS.skillID)
    FROM Opportunity_Skill OS
    INNER JOIN Student_Skill SS ON OS.skillID = SS.skillID
    WHERE OS.opportunityID = @opp_id AND SS.personID = @student_id;

    IF @TotalRequired = 0
        SET @MatchPercentage = 0.00;
    ELSE
        SET @MatchPercentage = (@StudentHas / @TotalRequired) * 100.00;

    RETURN @MatchPercentage;

END;
GO

CREATE PROCEDURE ClosePlacement
    @opp_id int,
    @offered_by_rep_id int
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Industry_Placement WHERE opportunityID = @opp_id AND offeredByRepID = @offered_by_rep_id)
    BEGIN
        UPDATE Opportunity
        SET [status] = 'Closed'
        WHERE opportunityID = @opp_id;
        PRINT 'Placement closed successfully.';
    END
    ELSE
    BEGIN
        PRINT 'Error: Placement not found or you do not have permission to close it.';
    END
END;
GO

CREATE PROCEDURE SubmitThesisTopic
    @provider_id int,
    @title varchar(200),
    @description varchar(1000),
    @app_open_date date,
    @app_close_date date,
    @capacity int,
    @location_mode varchar(30),
    @agreement_id int,
    @expected_outcomes varchar(500),
    @funding_info varchar(300),
    @travel_info varchar(300),
    @accommodation_info varchar(300),
    @supervisor_id int,
    @co_supervisor_id int
AS
BEGIN
    INSERT INTO Opportunity (title, [description], [type], [status], start_date, end_date, capacity, location_mode, agreementID)
    VALUES (@title, @description, 'Thesis Topic', 'Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id)
    DECLARE @new_opp_id INT;
    SET @new_opp_id = SCOPE_IDENTITY();

    INSERT INTO Thesis_Topic (opportunityID, expected_outcomes, funding_info, travel_info, accommodation_info, supervisorID, coSupervisorID, submitterID)
    VALUES (@new_opp_id, @expected_outcomes, @funding_info, @travel_info, @accommodation_info, @supervisor_id, @co_supervisor_id, @provider_id)

    PRINT 'Thesis Topic submitted successfully with Opp ID: ' + CAST(@new_opp_id AS VARCHAR(10));
END;
GO


CREATE PROCEDURE AddThesisArea
    @opp_id int,
    @area_id int
AS
BEGIN
    INSERT INTO ThesisTopic_ResearchArea (opportunityID, researchAreaID)
    VALUES (@opp_id, @area_id)
    PRINT 'Thesis Area added successfully';
END;
GO



CREATE PROCEDURE UpdateThesisTopic
    @opp_id int,
    @description varchar(1000),
    @capacity int,
    @app_close_date date
AS
BEGIN
    UPDATE Opportunity
    SET description = @description, capacity = @capacity, end_date = @app_close_date
    WHERE opportunityID = @opp_id
    PRINT 'Thesis Topic is updated successfully';
END;
GO

CREATE FUNCTION ViewMySubmittedTopics (@provider_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS topic, O.[status] AS [status], P1.full_name AS supervisor, P2.full_name AS co_supervisor,
    (SELECT COUNT(applicationID) FROM Application WHERE opportunityID = TT.opportunityID) AS applications,
    (SELECT COUNT(applicationID) FROM Application WHERE opportunityID = TT.opportunityID AND [status] = 'Accepted') AS accepted_students

    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opportunityID = O.opportunityID
    LEFT JOIN Person P1 ON TT.supervisorID = P1.personID
    LEFT JOIN Person P2 ON TT.coSupervisorID = P2.personID
    WHERE TT.submitterID = @provider_id
);
GO


CREATE FUNCTION ViewTopicsWithoutCoSupervisor ()
RETURNS TABLE
AS
RETURN
(
    SELECT  O.title AS topic, Provider.full_name AS provider, Supervisor.full_name AS supervisor, RA.[name] AS research_area
    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opportunityID = O.opportunityID
    LEFT JOIN Person Provider ON TT.submitterID = Provider.personID
    LEFT JOIN Person Supervisor ON TT.supervisorID = Supervisor.personID
    LEFT JOIN ThesisTopic_ResearchArea TA ON TT.opportunityID = TA.opportunityID
    LEFT JOIN Research_Area RA ON TA.researchAreaID = RA.researchAreaID
    WHERE TT.coSupervisorID IS NULL
);
GO


CREATE FUNCTION ViewMyProfile (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT Person.*, Student.GIU_number, Student.current_semester, Student.GPA, Student.language_level, Student.CV,
           Program.name AS program, Department.name AS department, Faculty.name AS faculty
    FROM Person
    Inner Join Student ON Person.personID = Student.personID
    Inner Join Program ON Student.programID = Program.programID
    Inner Join Department ON Program.departmentID = Department.departmentID
    Inner Join Faculty ON Department.facultyID = Faculty.facultyID
    WHERE Person.personID = @person_id
);
GO

CREATE FUNCTION ViewMyFields (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT f.name, f.description
    FROM Student
    Inner Join Program_Field ON Student.programID = Program_Field.programID
    Inner Join Field f ON Program_Field.fieldID = f.fieldID
    WHERE Student.personID = @person_id
);
GO

CREATE PROCEDURE UpdateStudentProfile
    @person_id int,
    @current_semester int,
    @language_level varchar(30),
    @cv varchar(300)
AS
BEGIN
    UPDATE Student
    SET current_semester = @current_semester,
        language_level = @language_level,
        CV = @cv
    WHERE personID = @person_id;
    PRINT 'Student profile updated successfully.';
END;
GO

CREATE PROCEDURE AddInterest
    @person_id int,
    @interest varchar(100)
AS
BEGIN
INSERT INTO Student_personal_interests (personID, interest) VALUES (@person_id, @interest);
PRINT 'Interest added successfully.';
END;
GO

CREATE PROCEDURE AddCompletedCourse
    @student_id int,
    @course_id int
AS
BEGIN
INSERT INTO Student_Course (personID, courseID) VALUES (@student_id, @course_id);
PRINT 'Completed course added successfully.';
END;
GO

CREATE PROCEDURE AddMySkill
    @student_id int,
    @skill_id int
AS
BEGIN
Insert INTO Student_Skill (personID, skillID) VALUES (@student_id, @skill_id);
PRINT 'Skill added successfully.';
END;
GO

CREATE FUNCTION BrowseOpenOpportunities (@type varchar(30))
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, o.location_mode, o.type, o.end_date AS app_close_date, o.capacity - (SELECT COUNT(*) FROM Application a WHERE a.opportunityID = o.opportunityID AND a.status = 'Accepted') AS remaining_capacity
    FROM Opportunity o
    WHERE o.type = @type AND o.status = 'Open'
);
GO


CREATE FUNCTION ViewOpportunityDetails (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.*,
           sp.duration AS short_duration,
           sp.location AS short_location,
           sp.hosting_arrangements,
           sp.hostUniversityID AS short_host_uni_id,
           mp.mobility_type,
           mp.duration AS mobility_duration,
           mp.sendingUnivID,
           mp.hostUnivID AS mobility_host_uni_id,
           tp.expected_outcomes,
           tp.funding_info,
           tp.travel_info,
           tp.accommodation_info,
           tp.submitterID,
           tp.supervisorID,
           tp.coSupervisorID,
           f.name AS field_name,
           p.name AS program_name,
           c.title AS prerequisite_course,
           s.name AS skill_name,
           olr.language_requirement
    FROM Opportunity o
    LEFT JOIN Short_Program sp ON o.opportunityID = sp.opportunityID
    LEFT JOIN Mobility_Program mp ON o.opportunityID = mp.opportunityID
    LEFT JOIN Thesis_Topic tp ON o.opportunityID = tp.opportunityID
    LEFT JOIN Opportunity_Field ofl ON o.opportunityID = ofl.opportunityID
    LEFT JOIN Field f ON ofl.fieldID = f.fieldID
    LEFT JOIN Opportunity_Program oep ON o.opportunityID = oep.opportunityID
    LEFT JOIN Program p ON oep.programID = p.programID
    LEFT JOIN Opportunity_Course opc ON o.opportunityID = opc.opportunityID
    LEFT JOIN Course c ON opc.courseID = c.courseID
    LEFT JOIN Opportunity_Skill os ON o.opportunityID = os.opportunityID
    LEFT JOIN Skill s ON os.skillID = s.skillID
    LEFT JOIN Opportunity_language_requirements olr ON o.opportunityID = olr.opportunityID
    WHERE o.opportunityID = @opp_id
);
GO

CREATE FUNCTION ViewEligibleOpportunities (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.*
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND o.opportunityID IN (SELECT opportunityID
                       FROM Opportunity_Program
                       WHERE programID = (SELECT programID
                                           FROM Student
                                           WHERE personID = @student_id))
      AND o.opportunityID NOT IN (SELECT opportunityID
                           FROM Opportunity_Course
                           WHERE courseID NOT IN (SELECT courseID
                                                   FROM Student_Course
                                                   WHERE personID = @student_id))
      AND o.opportunityID NOT IN (SELECT opportunityID
                           FROM Opportunity_Skill
                           WHERE skillID NOT IN (SELECT skillID
                                                  FROM Student_Skill
                                                  WHERE personID = @student_id))
);
GO

CREATE FUNCTION ViewMissingRequirements (@student_id INT, @opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT
        opc.opportunityID,
        opc.courseID AS requirement_id,
        'Course' AS requirement_type
    FROM Opportunity_Course opc
    LEFT JOIN Student_Course cc
        ON opc.courseID = cc.courseID
        AND cc.personID = @student_id
    WHERE opc.opportunityID = @opp_id
      AND cc.courseID IS NULL

    UNION ALL

    SELECT
        os.opportunityID,
        os.skillID AS requirement_id,
        'Skill' AS requirement_type
    FROM Opportunity_Skill os
    LEFT JOIN Student_Skill ss
        ON os.skillID = ss.skillID
        AND ss.personID = @student_id
    WHERE os.opportunityID = @opp_id
      AND ss.skillID IS NULL
);
GO



CREATE FUNCTION RecommendThesisTopics
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        tp.opportunityID,
        o.title,

        (
            SELECT COUNT(DISTINCT ra.fieldID)
            FROM ThesisTopic_ResearchArea ta
            INNER JOIN Research_Area ra
                ON ta.researchAreaID = ra.researchAreaID
            INNER JOIN Program_Field pf
                ON ra.fieldID = pf.fieldID
            INNER JOIN Student s
                ON pf.programID = s.programID
            WHERE ta.opportunityID = o.opportunityID
              AND s.personID = @student_id
        )
        +
        (
            SELECT COUNT(*)
            FROM Opportunity_Skill os
            INNER JOIN Student_Skill ss
                ON os.skillID = ss.skillID
            WHERE os.opportunityID = o.opportunityID
              AND ss.personID = @student_id
        ) AS match_score

    FROM Opportunity o
    INNER JOIN Thesis_Topic tp
        ON o.opportunityID = tp.opportunityID

    WHERE o.status = 'Open'

    ORDER BY match_score DESC
    
);
GO


CREATE PROCEDURE SubmitApplication
    @student_id INT, @opp_id INT, @info VARCHAR(500)
AS
BEGIN
    IF (SELECT COUNT(*) FROM Opportunity WHERE opportunityID = @opp_id AND status = 'Open') = 0
    BEGIN
        PRINT 'Cannot submit application. Opportunity is not open.';
    END
    ELSE IF (SELECT COUNT(*) FROM Application WHERE personID = @student_id AND opportunityID = @opp_id) > 0
    BEGIN
        PRINT 'Cannot submit application. You have already applied for this opportunity.';
    END
    ELSE IF @opp_id NOT IN (SELECT opportunityID FROM dbo.ViewEligibleOpportunities(@student_id))
    BEGIN
        PRINT 'Cannot submit application. You are not eligible for this opportunity.';
    END
    ELSE
    BEGIN
        INSERT INTO Application (personID, opportunityID, application_date, status, application_info)
        VALUES (@student_id, @opp_id, GETDATE(), 'Pending', @info);
        PRINT 'Application submitted successfully.';
    END
END;
GO

CREATE PROCEDURE UploadApplicationDocument
    @app_id int, @doc_type varchar(50), @file_ref varchar(300)
AS
BEGIN
    INSERT INTO Application_Document (applicationID, document_type, file_reference, upload_date)
    VALUES (@app_id, @doc_type, @file_ref, GETDATE());
    PRINT 'Application document uploaded successfully.';
END;
GO

CREATE PROCEDURE WithdrawApplication
    @app_id INT, @student_id INT
AS
BEGIN
    IF (SELECT COUNT(*) FROM Application
        WHERE applicationID = @app_id AND personID = @student_id AND status = 'Pending') = 0
    BEGIN
        PRINT 'Cannot withdraw application. It was not found or is no longer pending.';
    END
    ELSE
    BEGIN
        UPDATE Application
        SET status = 'Withdrawn'
        WHERE applicationID = @app_id AND personID = @student_id;
        PRINT 'Application withdrawn successfully.';
    END
END;
GO

CREATE FUNCTION ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT a.applicationID, o.title, o.type, a.application_date, a.status, a.decision_date,
           (SELECT MIN(i.interview_date)
            FROM Interview i
            WHERE i.applicationID = a.applicationID AND i.interview_date > GETDATE()) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opportunityID = o.opportunityID
    WHERE a.personID = @student_id
);
GO

CREATE FUNCTION ViewMyInterviews (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, i.interview_date, i.interview_time, i.location_meeting_mode, i.outcome
    FROM Interview i INNER JOIN Application a ON i.applicationID = a.applicationID
    INNER JOIN Opportunity o ON a.opportunityID = o.opportunityID
    WHERE a.personID = @student_id
);
GO

CREATE FUNCTION HasAcceptedThesis (@student_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @result BIT;

    IF EXISTS (SELECT *
               FROM Application a
               INNER JOIN Thesis_Topic tp ON a.opportunityID = tp.opportunityID
               WHERE a.personID = @student_id AND a.status = 'Accepted')
        SET @result = 1;
    ELSE
        SET @result = 0;

    RETURN @result;
END;
GO

CREATE FUNCTION ViewMyParticipations (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, p.start_date, p.end_date, p.status, 'Mobility' AS type
    FROM Mobility m INNER JOIN Participation p ON m.participationID = p.participationID
    INNER JOIN Application a ON p.applicationID = a.applicationID
    INNER JOIN Opportunity o ON a.opportunityID = o.opportunityID
    WHERE a.personID = @student_id
    UNION ALL
    SELECT o.title, p.start_date, p.end_date, p.status, 'Program' AS type
    FROM Program_Participation pp INNER JOIN Participation p ON pp.participationID = p.participationID
    INNER JOIN Application a ON p.applicationID = a.applicationID
    INNER JOIN Opportunity o ON a.opportunityID = o.opportunityID
    WHERE a.personID = @student_id
);
GO


CREATE FUNCTION ViewMyCourseEquivalencies
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        CE.host_course_title AS HostCourse,
        CE.host_course_credits AS HostCredits,
        C.title AS GIUCourse,
        CE.transferred_credits AS TransferredCredits,
        CE.approval_status AS ApprovalStatus
    FROM Application A
    INNER JOIN Participation P
        ON A.applicationID = P.applicationID
    INNER JOIN Mobility M
        ON P.participationID = M.participationID
    INNER JOIN Course_Equivalency CE
        ON M.participationID = CE.participationID
    INNER JOIN Course C
        ON CE.courseID = C.courseID
    WHERE A.personID = @student_id
);
GO

CREATE FUNCTION BrowseFunding
(
    @type VARCHAR(30)
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        fundingID,
        name,
        funding_agency,
        type,
        amount,
        application_deadline,
        eligibility_conditions,
        status
    FROM Funding_Opportunity
    WHERE type = @type
      AND status = 'Open'
    ORDER BY application_deadline
    
);
GO

CREATE PROCEDURE NotifyApplicationStatus
    @app_id INT
AS
BEGIN
    DECLARE @student_id INT;
    DECLARE @status VARCHAR(30);
    DECLARE @message VARCHAR(255);

    SELECT
        @student_id = personID,
        @status = status
    FROM Application
    WHERE applicationID = @app_id;

    IF @student_id IS NULL
    BEGIN
        PRINT 'Application not found';
        RETURN;
    END;

    SET @message = 'Your application status is now: ' + @status;

    INSERT INTO Notification
    (
        message_content,
        timestamp,
        category,
        urgency,
        read_status,
        personID
    )
    VALUES
    (
        @message,
        GETDATE(),
        'Application',
        'Normal',
        0,
        @student_id
    );

    SELECT @message AS NotificationMessage;
END;
GO

CREATE FUNCTION ViewMyNotifications
(
    @recipient_id INT,
    @unread_only BIT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        notificationID,
        message_content,
        [timestamp],
        category,
        urgency,
        read_status
    FROM Notification
    WHERE personID = @recipient_id
      AND (@unread_only = 0 OR read_status = 0)
    ORDER BY [timestamp]
    
);
GO

CREATE FUNCTION GetUnreadCount
(
    @recipient_id INT
)
RETURNS INT
AS
BEGIN
    DECLARE @count INT;

    SELECT @count = COUNT(*)
    FROM Notification
    WHERE personID = @recipient_id
      AND read_status = 0;

    RETURN @count;
END;
GO

CREATE PROCEDURE MarkNotificationRead
    @notif_id INT,
    @recipient_id INT
AS
BEGIN
    UPDATE Notification
    SET read_status = 1
    WHERE notificationID = @notif_id
      AND personID = @recipient_id;

    IF @@ROWCOUNT > 0
        PRINT 'Notification marked as read';
    ELSE
        PRINT 'Notification not found';
END;
GO

CREATE PROCEDURE MarkAllNotificationsRead
    @recipient_id INT
AS
BEGIN
    DECLARE @updated_count INT;

    UPDATE Notification
    SET read_status = 1
    WHERE personID = @recipient_id
      AND read_status = 0;

    SET @updated_count = @@ROWCOUNT;

    SELECT CAST(@updated_count AS VARCHAR(10))
           + ' notifications marked as read' AS Confirmation;
END;
GO
