

CREATE PROCEDURE AddProjectArea
    @project_id int,
    @area_id int

AS
BEGIN
    INSERT INTO Project_Area (project_id, area_id)
    VALUES (@project_id,@area_id)

    PRINT 'Research Area is Added Successfully';

END;

GO

