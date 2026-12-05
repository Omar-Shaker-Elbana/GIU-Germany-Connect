
CREATE PROCEDURE RegisterTopicProvider(@person_id int)
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Topic_Provider WHERE person_id = @person_id)
    BEGIN
        INSERT INTO Topic_Provider(person_id) VALUES (@person_id);
        PRINT 'User Registered';
    END
    ELSE
    BEGIN
        PRINT 'User Already Registered';
    END
end;

GO

