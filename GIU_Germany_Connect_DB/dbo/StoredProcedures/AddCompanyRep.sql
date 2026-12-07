
CREATE PROCEDURE dbo.AddCompanyRep(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @company_name varchar(150),
    @sector varchar(100),
    @position varchar(100),
    @location varchar(100),
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
    VALUES (@full_name, @email, @phone, 'Active', @password);
    SET @person_id = SCOPE_IDENTITY();

    INSERT INTO Company_Rep(person_id, company_name, sector, position, location)
    VALUES (@person_id, @company_name, @sector, @position, @location);

    SELECT CAST(1 AS bit) AS Success, 'Company representative account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

