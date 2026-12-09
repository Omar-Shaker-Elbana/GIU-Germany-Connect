
CREATE PROCEDURE dbo.AddPartnerProfessor(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @title varchar(50),
    @pdept_id int,
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @pdept_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Partner_Department WHERE pdept_id = @pdept_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'The selected partner department does not exist.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO Partner_Professor(person_id, title, pdept_id)
        VALUES (@person_id, @title, @pdept_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The partner professor account could not be created. Please check the details and try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'Partner professor account created successfully.' AS Message, @person_id AS PersonId;
END;
GO

