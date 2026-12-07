

CREATE PROCEDURE AddPartnerUniversity
    (@name nvarchar(150),
    @country nvarchar(60),
    @city nvarchar(60),
    @description nvarchar(500),
    @partnership_status varchar(30),
    @contact_info nvarchar(300))
AS
BEGIN
    SET XACT_ABORT ON;

    DECLARE @uni_id int;

    -- The columns are VARCHAR: reject text that would silently turn into '?'.
    IF @name COLLATE Latin1_General_BIN2 <> CAST(CAST(@name AS varchar(150)) AS nvarchar(150)) COLLATE Latin1_General_BIN2
       OR @country COLLATE Latin1_General_BIN2 <> CAST(CAST(@country AS varchar(60)) AS nvarchar(60)) COLLATE Latin1_General_BIN2
       OR @city COLLATE Latin1_General_BIN2 <> CAST(CAST(@city AS varchar(60)) AS nvarchar(60)) COLLATE Latin1_General_BIN2
       OR @description COLLATE Latin1_General_BIN2 <> CAST(CAST(@description AS varchar(500)) AS nvarchar(500)) COLLATE Latin1_General_BIN2
       OR @contact_info COLLATE Latin1_General_BIN2 <> CAST(CAST(@contact_info AS varchar(300)) AS nvarchar(300)) COLLATE Latin1_General_BIN2
        THROW 50001, 'The text contains characters this database cannot store. Please use Latin letters only (accented letters such as u-umlaut or e-acute are fine).', 1;

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' OR @country IS NULL OR LTRIM(RTRIM(@country)) = ''
        THROW 50003, 'University name and country are required.', 1;

    -- The table has no CHECK on the status, so it is enforced here.
    IF @partnership_status IS NULL OR @partnership_status NOT IN ('Active', 'Pending', 'Inactive')
        THROW 50003, 'Partnership status is not allowed.', 1;

    -- Both inserts succeed together or neither is kept.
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

    PRINT 'Partner University added successfully.';
END;

GO