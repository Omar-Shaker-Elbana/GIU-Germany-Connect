
CREATE FUNCTION ViewMissingRequirements (@student_id INT, @opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT
        opc.opp_id,
        opc.course_id AS requirement_id,
        'Course' AS requirement_type
    FROM Opp_Prereq_Course opc
    LEFT JOIN Completed_Course cc
        ON opc.course_id = cc.course_id
        AND cc.student_id = @student_id
    WHERE opc.opp_id = @opp_id
      AND cc.course_id IS NULL

    UNION ALL

    SELECT
        os.opp_id,
        os.skill_id AS requirement_id,
        'Skill' AS requirement_type
    FROM Opp_Skill os
    LEFT JOIN Student_Skill ss
        ON os.skill_id = ss.skill_id
        AND ss.student_id = @student_id
    WHERE os.opp_id = @opp_id
      AND ss.skill_id IS NULL
);

GO

