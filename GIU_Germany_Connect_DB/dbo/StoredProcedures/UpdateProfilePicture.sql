CREATE PROCEDURE dbo.UpdateProfilePicture
    @person_id INT,
    @profile_picture VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Person WHERE person_id = @person_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'User not found.' AS Message;
        RETURN;
    END

    UPDATE dbo.Person
    SET profile_picture = @profile_picture
    WHERE person_id = @person_id;

    SELECT CAST(1 AS bit) AS Success, 'Profile picture updated successfully.' AS Message;
END;
GO
