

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
    
    SET @uni_id = SCOPE_IDENTITY();
    
    INSERT INTO Partner_University (uni_id, partnership_status, contact_info)
    VALUES (@uni_id, @partnership_status, @contact_info);
    
    PRINT 'Partner University added successfully.';
END;

GO

