

CREATE PROCEDURE UpdateCompanyProfile
    @person_id int,
    @company_name varchar(150),
    @sector varchar(100),
    @position varchar(100),
    @location varchar(100)

AS
BEGIN
    UPDATE Company_Rep
    SET company_name = @company_name, sector = @sector, position = @position, location = @location
    WHERE person_id = @person_id

    PRINT 'Company Details are Updated Successfully.';
END;

GO

