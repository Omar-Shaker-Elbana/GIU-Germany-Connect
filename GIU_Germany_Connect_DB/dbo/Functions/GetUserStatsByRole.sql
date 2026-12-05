
CREATE FUNCTION GetUserStatsByRole()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        RoleName AS Role, 
        COUNT(person_id) AS NumberOfPersons,
        SUM(CASE WHEN account_status = 'Active' THEN 1 
        ELSE 0 
        END) AS ActiveAccounts
    FROM (
        SELECT 'Student' AS RoleName, P.person_id, P.account_status FROM Person P INNER JOIN Student S ON P.person_id = S.person_id
        UNION ALL

        SELECT 'GIU Academic', P.person_id , P.account_status FROM Person P INNER JOIN GIU_Academic G ON P.person_id = G.person_id
        UNION ALL
        SELECT 'Partner Professor', P.person_id, P.account_status FROM Person P INNER JOIN Partner_Professor PP ON P.person_id = PP.person_id
        UNION ALL
        SELECT 'Company Representative' , P.person_id, P.account_status FROM Person P INNER JOIN Company_Rep CR ON P.person_id = CR.person_id
        UNION ALL
        SELECT 'Interviewer', P.person_id , P.account_status FROM Person P INNER JOIN Interviewer I ON P.person_id = I.person_id
        UNION ALL
        SELECT 'Topic Provider'  , P.person_id, P.account_status FROM Person P INNER JOIN Topic_Provider TP ON P.person_id = TP.person_id
    ) AS UserRoles
    GROUP BY RoleName
);

GO

