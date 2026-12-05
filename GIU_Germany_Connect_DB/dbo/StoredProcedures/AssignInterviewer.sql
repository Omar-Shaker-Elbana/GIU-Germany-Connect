
CREATE PROCEDURE AssignInterviewer
    @interview_id INT,
    @interviewer_id INT
AS
BEGIN
    INSERT INTO Conducts_Interview (interviewer_id, interview_id)
    VALUES (@interviewer_id, @interview_id);
    
    SELECT 'Interviewer assigned successfully' AS Message;
END;

GO

