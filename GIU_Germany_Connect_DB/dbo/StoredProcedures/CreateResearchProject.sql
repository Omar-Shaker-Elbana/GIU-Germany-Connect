

CREATE PROCEDURE CreateResearchProject
(@title varchar(200), @description varchar(1000), @start_date date, @end_date date,
@res_agreement_id int, @academic_id int)

AS
BEGIN

    INSERT INTO Research_Project (title,description,start_date,end_date, res_agreement_id,status)
    VALUES (@title, @description, @start_date, @end_date,@res_agreement_id,'Active')

    DECLARE @new_project_id INT;
    SET @new_project_id = SCOPE_IDENTITY();

    INSERT INTO GIU_Participates (project_id, academic_id, role)
    VALUES (@new_project_id, @academic_id, 'Principal Investigator')

    PRINT 'Project created successfully with ID: ' + CAST(@new_project_id AS varchar(10));
END;

GO

