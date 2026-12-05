
CREATE PROCEDURE AddGIUParticipant
     @academic_id int,
     @project_id int,
     @role varchar(50)
AS
BEGIN
    INSERT INTO GIU_Participates (academic_id, project_id, role)
    VALUES (@academic_id,@project_id,@role)

    PRINT 'GIU Participant is Added Successfully';

END;

GO

