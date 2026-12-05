
CREATE FUNCTION HasAcceptedThesis (@student_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @result BIT;

    IF EXISTS (SELECT *
               FROM Application a
               INNER JOIN Thesis_Topic tp ON a.opp_id = tp.opp_id
               WHERE a.student_id = @student_id AND a.status = 'Accepted')
        SET @result = 1;
    ELSE
        SET @result = 0;

    RETURN @result;
END;

GO

