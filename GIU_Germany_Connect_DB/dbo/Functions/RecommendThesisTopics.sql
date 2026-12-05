


CREATE FUNCTION RecommendThesisTopics
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        tp.opp_id,
        o.title,

        (
            SELECT COUNT(DISTINCT ra.field_id)
            FROM Thesis_Area ta
            INNER JOIN Research_Area ra
                ON ta.area_id = ra.area_id
            INNER JOIN Program_Field pf
                ON ra.field_id = pf.field_id
            INNER JOIN Student s
                ON pf.program_id = s.program_id
            WHERE ta.opp_id = o.opp_id
              AND s.person_id = @student_id
        )
        +
        (
            SELECT COUNT(*)
            FROM Opp_Skill os
            INNER JOIN Student_Skill ss
                ON os.skill_id = ss.skill_id
            WHERE os.opp_id = o.opp_id
              AND ss.student_id = @student_id
        ) AS match_score

    FROM Opportunity o
    INNER JOIN Thesis_Topic tp
        ON o.opp_id = tp.opp_id

    WHERE o.status = 'Open'

    ORDER BY match_score DESC
    
);

GO

