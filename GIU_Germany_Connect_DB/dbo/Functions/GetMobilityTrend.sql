


CREATE FUNCTION GetMobilityTrend()
RETURNS TABLE
AS
RETURN
(
    SELECT
        Y1.MobilityYear AS [Year],
        Y1.MobilitiesCount AS NumberOfMobilities,

        ISNULL(
            Y1.MobilitiesCount - Y2.MobilitiesCount,
            Y1.MobilitiesCount
        ) AS ChangeFromPreviousYear

    FROM
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y1

    LEFT JOIN
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y2
        ON Y1.MobilityYear = Y2.MobilityYear + 1
);

GO

