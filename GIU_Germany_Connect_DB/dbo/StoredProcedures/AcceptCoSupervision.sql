
CREATE PROCEDURE AcceptCoSupervision
    @opp_id int, @co_supervisor_id int
AS
BEGIN
    UPDATE Thesis_Topic
    SET co_supervisor_id = @co_supervisor_id
    WHERE opp_id = @opp_id;
    PRINT 'Accepted co-supervision successfully.';
END;

GO

