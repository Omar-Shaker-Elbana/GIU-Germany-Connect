
CREATE FUNCTION GetTopPartners(@top_n int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (@top_n)
        U.name AS PartnerUniversity,
        COUNT(A.app_id) AS AcceptedStudents
    FROM Partner_University PU
    INNER JOIN University U ON PU.uni_id = U.uni_id
    INNER JOIN Cooperation_Agreement CA ON PU.uni_id = CA.partner_uni_id
    INNER JOIN Opportunity O ON CA.agreement_id = O.agreement_id
    INNER JOIN Application A ON O.opp_id = A.opp_id
    WHERE A.status = 'Accepted'
    GROUP BY U.name
    ORDER BY AcceptedStudents DESC
);

GO

