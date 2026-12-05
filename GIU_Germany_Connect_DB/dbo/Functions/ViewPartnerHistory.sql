
-- 9) View the complete cooperation history with a partner university
CREATE FUNCTION ViewPartnerHistory(@partner_uni_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        'Agreement' AS Type, CA.title AS Title, CA.start_date AS StartDate, CA.end_date AS EndDate, CA.status AS Status
    FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Opportunity', O.title, O.app_open_date, O.app_close_date, O.status
    FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Professor Visit', V.purpose, V.start_date, V.end_date, V.status
    FROM Professor_Visit V 
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PD.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Research Project', RP.title, RP.start_date, RP.end_date, RP.status
    FROM Research_Project RP 
    INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id
    INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
);

GO

