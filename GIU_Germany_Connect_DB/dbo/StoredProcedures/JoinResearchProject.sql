
CREATE PROCEDURE JoinResearchProject
    @partner_prof_id int, @project_id int, @role varchar(50)
AS
BEGIN
    INSERT INTO PP_Participates (project_id, partner_prof_id, role)
    VALUES (@project_id, @partner_prof_id, @role);
    PRINT 'Joined research project successfully.';
END;

GO

