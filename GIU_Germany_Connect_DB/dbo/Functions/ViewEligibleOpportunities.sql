
CREATE FUNCTION ViewEligibleOpportunities (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.*
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND o.app_open_date IS NOT NULL
      AND o.app_close_date IS NOT NULL
      AND CAST(GETDATE() AS date) >= o.app_open_date
      AND CAST(GETDATE() AS date) <= o.app_close_date
      AND o.opp_id IN (SELECT opp_id
                       FROM Opp_Eligible_Program
                       WHERE program_id = (SELECT program_id
                                           FROM Student
                                           WHERE person_id = @student_id))
      AND o.opp_id NOT IN (SELECT opp_id
                           FROM Opp_Prereq_Course
                           WHERE course_id NOT IN (SELECT course_id
                                                   FROM Completed_Course
                                                   WHERE student_id = @student_id))
      AND o.opp_id NOT IN (SELECT opp_id
                           FROM Opp_Skill
                           WHERE skill_id NOT IN (SELECT skill_id
                                                  FROM Student_Skill
                                                  WHERE student_id = @student_id))
);

GO

