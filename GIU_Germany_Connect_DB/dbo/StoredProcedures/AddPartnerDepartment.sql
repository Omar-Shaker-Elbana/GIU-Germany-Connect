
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

