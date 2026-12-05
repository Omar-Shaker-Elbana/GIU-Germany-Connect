

CREATE PROCEDURE AddThesisArea
    @opp_id int,
    @area_id int
AS
BEGIN
    INSERT INTO Thesis_Area (opp_id, area_id)
    VALUES (@opp_id, @area_id)
    PRINT 'Thesis Area added successfully';
END;

GO

