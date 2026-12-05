

CREATE FUNCTION ViewMyCourseEquivalencies
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        CE.host_course_title AS HostCourse,
        CE.host_credits AS HostCredits,
        C.title AS GIUCourse,
        CE.transferred_credits AS TransferredCredits,
        CE.approval_status AS ApprovalStatus
    FROM Application A
    INNER JOIN Participation P
        ON A.app_id = P.app_id
    INNER JOIN Mobility M
        ON P.part_id = M.part_id
    INNER JOIN Course_Equivalency CE
        ON M.part_id = CE.part_id
    INNER JOIN Course C
        ON CE.giu_course_id = C.course_id
    WHERE A.student_id = @student_id
);

GO

