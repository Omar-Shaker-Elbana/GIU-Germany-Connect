CREATE FUNCTION ViewOpportunityApplications (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        a.app_id AS application,
        p.full_name AS student_name,
        COALESCE(prog.name, 'No program') AS program,
        s.gpa,
        a.app_date AS application_date,
        a.status,
        (SELECT COUNT(*) FROM Application_Document d WHERE d.app_id = a.app_id) AS uploaded_documents
    FROM Application a
    INNER JOIN Student s ON a.student_id = s.person_id
    INNER JOIN Person p ON s.person_id = p.person_id
    LEFT JOIN Program prog ON s.program_id = prog.program_id
    WHERE a.opp_id = @opp_id
);

GO

