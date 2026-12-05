

CREATE FUNCTION CheckEligibility (@student_id int, @opp_id int)
RETURNS bit
AS
BEGIN
    DECLARE @is_eligible bit = 1;
    DECLARE @student_program int;
    SELECT @student_program = program_id FROM Student WHERE person_id = @student_id;

    IF NOT EXISTS (
    SELECT 1 FROM Opp_Eligible_Program
    WHERE opp_id = @opp_id AND program_id = @student_program
    )
    BEGIN
        SET @is_eligible = 0;
    END

    IF EXISTS (
    SELECT course_id FROM Opp_Prereq_Course WHERE opp_id = @opp_id
    EXCEPT
    SELECT course_id FROM Completed_Course WHERE student_id = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END


    IF EXISTS (
    SELECT skill_id FROM Opp_Skill WHERE opp_id = @opp_id
    EXCEPT
    SELECT skill_id FROM Student_Skill WHERE student_id = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END

    RETURN @is_eligible;

END;

GO

