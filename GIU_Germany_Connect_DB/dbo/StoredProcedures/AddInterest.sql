
CREATE PROCEDURE AddInterest
    @person_id int,
    @interest varchar(100)
AS
BEGIN
INSERT INTO Student_Interest (person_id, interest) VALUES (@person_id, @interest);
PRINT 'Interest added successfully.';
END;

GO

