

CREATE PROCEDURE LinkProjectToFunding
    @project_id int,
    @fund_id int

AS
BEGIN

    INSERT INTO Project_Targets_Fund (project_id,fund_id)
    VALUES (@project_id, @fund_id)

    PRINT 'Project is linked to Funding Successfully';

END;

GO

