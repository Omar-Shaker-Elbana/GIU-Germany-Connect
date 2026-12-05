
CREATE FUNCTION RankPartnersByActivity()
RETURNS TABLE
AS
RETURN
(
    SELECT
        U.name AS PartnerUniversity,
        A.TotalActivities,
        RANK() OVER (ORDER BY A.TotalActivities DESC) AS ActivityRank
    FROM Partner_University PU
    INNER JOIN University U ON PU.uni_id = U.uni_id
    CROSS APPLY
    (
        SELECT
            (SELECT COUNT(*) FROM Cooperation_Agreement CA
             WHERE CA.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Opportunity O
             INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Professor_Visit V
             INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
             INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
             WHERE PD.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Research_Project RP
             INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id
             INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)
            AS TotalActivities
    ) A
);

GO

