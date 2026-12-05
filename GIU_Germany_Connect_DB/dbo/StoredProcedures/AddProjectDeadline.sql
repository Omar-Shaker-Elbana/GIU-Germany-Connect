

CREATE PROCEDURE AddProjectDeadline
    @project_id int,
    @deadline date

AS
BEGIN

    INSERT INTO Project_Deadline (project_id, deadline)
    VALUES (@project_id, @deadline)

    PRINT 'Project Deadline is Added Successfully';

END;

GO

