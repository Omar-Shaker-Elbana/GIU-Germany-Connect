CREATE PROCEDURE AddPartnerUniversity
    (@name varchar(150),
    @country varchar(60),
    @city varchar(60),
    @description varchar(500),
    @partnership_status varchar(30),
    @contact_info varchar(300))
AS
BEGIN
    SET XACT_ABORT ON;

    DECLARE @uni_id int;

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' OR @country IS NULL OR LTRIM(RTRIM(@country)) = ''
       OR @city IS NULL OR LTRIM(RTRIM(@city)) = ''
        THROW 50003, 'University name, country and city are required.', 1;

    -- The table has no CHECK on the status, so it is enforced here.
    IF @partnership_status IS NULL OR @partnership_status NOT IN ('Active', 'Pending', 'Inactive')
        THROW 50003, 'Partnership status is not allowed.', 1;

    -- Both inserts succeed together or neither is kept.
    BEGIN TRY
        BEGIN TRANSACTION;

        -- The table has no UNIQUE constraint, so the duplicate check is locked and done here.
        IF EXISTS (SELECT 1 FROM University WITH (UPDLOCK, HOLDLOCK) WHERE name = @name AND country = @country)
            THROW 50002, 'A university with that name already exists in that country.', 1;

        INSERT INTO University (name, country, city, description)
        VALUES (@name, @country, @city, @description);

        SET @uni_id = SCOPE_IDENTITY();

        INSERT INTO Partner_University (uni_id, partnership_status, contact_info)
        VALUES (@uni_id, @partnership_status, @contact_info);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    PRINT 'Partner University added successfully.';
END;

GO
