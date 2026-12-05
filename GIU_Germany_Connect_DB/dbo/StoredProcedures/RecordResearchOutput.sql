

CREATE PROCEDURE RecordResearchOutput
    @project_id int,
    @type varchar(30),
    @title varchar(200),
    @date date,
    @reference varchar(200),
    @status varchar(30)

AS
BEGIN

    INSERT INTO Research_Output (project_id, [type], title, [date], reference, [status])
    VALUES (@project_id, @type, @title, @date, @reference, @status)

    DECLARE @new_output_id INT;
    SET @new_output_id = SCOPE_IDENTITY();

    PRINT 'Research Output Recorded successfully with output_id: ' + CAST(@new_output_id AS VARCHAR(10));
END;

GO

