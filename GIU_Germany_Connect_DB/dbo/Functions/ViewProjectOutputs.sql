

CREATE FUNCTION ViewProjectOutputs (@project_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
    output_id,[type],title,[date],reference,[status],project_id
    FROM Research_Output
    WHERE project_id = @project_id
    ORDER BY [date]
    
);

GO

