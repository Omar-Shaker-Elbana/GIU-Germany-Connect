CREATE PROCEDURE dbo.RegisterSystemAdmin
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30),
    @password VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    INSERT INTO dbo.Person (full_name, email, phone, account_status, [password])
    VALUES (@full_name, @email, @phone, 'Active', @password);

    DECLARE @person_id INT = SCOPE_IDENTITY();

    INSERT INTO dbo.System_Admin (person_id)
    VALUES (@person_id);

    SELECT CAST(1 AS bit) AS Success, 'System admin account created successfully.' AS Message, @person_id AS PersonId;
END;
GO
