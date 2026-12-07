CREATE PROCEDURE dbo.UserLogin
    @email VARCHAR(150),
    @password VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @person_id INT;
    DECLARE @status VARCHAR(20);
    DECLARE @name VARCHAR(150);
    DECLARE @stored_password VARCHAR(100);

    SELECT @person_id = p.person_id,
           @status = p.account_status,
           @name = p.full_name,
           @stored_password = p.[password]
    FROM dbo.Person p
    WHERE p.email = @email;

    IF @person_id IS NULL OR @stored_password IS NULL OR @stored_password <> @password
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Invalid email or password.' AS Message,
               CAST(NULL AS int) AS PersonId, CAST(NULL AS varchar(150)) AS FullName, CAST(NULL AS varchar(50)) AS Role;
        RETURN;
    END

    IF @status <> 'Active'
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Account is not active. Please contact an administrator.' AS Message,
               @person_id AS PersonId, @name AS FullName, CAST(NULL AS varchar(50)) AS Role;
        RETURN;
    END

    DECLARE @role VARCHAR(50) = 'User';
    IF EXISTS (SELECT 1 FROM dbo.System_Admin WHERE person_id = @person_id) SET @role = 'Admin';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Student WHERE person_id = @person_id) SET @role = 'Student';
    ELSE IF EXISTS (SELECT 1 FROM dbo.GIU_Academic WHERE person_id = @person_id) SET @role = 'Coordinator';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Topic_Provider WHERE person_id = @person_id) SET @role = 'TopicProvider';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Company_Rep WHERE person_id = @person_id) SET @role = 'CompanyRep';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Partner_Professor WHERE person_id = @person_id) SET @role = 'PartnerProfessor';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Interviewer WHERE person_id = @person_id) SET @role = 'Interviewer';

    DECLARE @profile_picture VARCHAR(500);
    SELECT @profile_picture = p.profile_picture FROM dbo.Person p WHERE p.person_id = @person_id;

    SELECT CAST(1 AS bit) AS Success, 'Login successful.' AS Message,
           @person_id AS PersonId, @name AS FullName, @role AS Role, @profile_picture AS ProfilePicture;
END;
GO
