CREATE PROCEDURE AddOpportunityPrerequisite
    @opp_id INT,
    @course_id INT

AS
BEGIN
    INSERT INTO Opp_Prereq_Course (opp_id, course_id)
    VALUES (@opp_id, @course_id);
    

    SELECT 'Prerequisite course added successfully' AS Message;
END;

GO

