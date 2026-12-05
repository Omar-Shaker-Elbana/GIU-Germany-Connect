CREATE PROCEDURE RegisterInterviewer(@person_id int, @role varchar(100))
AS
BEGIN


IF NOT EXISTS(SELECT 1 FROM Interviewer WHERE person_id = @person_id)
BEGIN
    INSERT INTO Interviewer(person_id,role) VALUES(@person_id,@role);
     PRINT 'Interviewer registered successfully';
END
ELSE
    BEGIN
        PRINT 'User is already registered as an interviewer';
    END
end;

GO

