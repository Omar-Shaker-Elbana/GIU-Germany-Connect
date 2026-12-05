
CREATE FUNCTION GetPartnerDashboard()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        U.name AS PartnerUniversity,
        (SELECT COUNT(*) FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = PU.uni_id AND CA.status = 'Active') AS ActiveAgreements,
        
        (SELECT COUNT(*) FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS Opportunities,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Opportunity O ON A.opp_id = O.opp_id INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id AND A.status = 'Accepted') AS AcceptedStudents,
        
        (SELECT COUNT(*) FROM Professor_Visit V INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id WHERE PD.partner_uni_id = PU.uni_id) AS Visits,
        
        (SELECT COUNT(*) FROM Research_Project RP INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS ResearchProjects
    FROM Partner_University PU
   INNER JOIN University U ON PU.uni_id = U.uni_id
);

GO

