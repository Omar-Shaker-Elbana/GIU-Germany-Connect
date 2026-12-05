

CREATE FUNCTION ViewOpportunityDetails (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    -- NOTE: field_name / program_name / prerequisite_course / skill_name / language_req
    -- are comma-separated lists (via STRING_AGG), not single values. The previous version
    -- LEFT JOINed five independent one-to-many tables directly onto Opportunity, which
    -- cross-multiplied them (e.g. 3 eligible programs x 2 skills = 6 duplicate rows for a
    -- single opportunity, with false pairings between unrelated attributes). Aggregating
    -- each list in its own correlated subquery keeps this to one row per opportunity.
    SELECT o.*,
           sp.duration AS short_duration,
           sp.location AS short_location,
           sp.hosting_arrangements,
           sp.host_uni_id AS short_host_uni_id,
           mp.mobility_type,
           mp.duration AS mobility_duration,
           mp.sending_uni_id,
           mp.host_uni_id AS mobility_host_uni_id,
           tp.expected_outcomes,
           tp.funding_info,
           tp.travel_info,
           tp.accommodation_info,
           tp.provider_id,
           tp.supervisor_id,
           tp.co_supervisor_id,
           (SELECT STRING_AGG(f.name, ', ') FROM Opp_Field ofl JOIN Field f ON ofl.field_id = f.field_id WHERE ofl.opp_id = o.opp_id) AS field_name,
           (SELECT STRING_AGG(p.name, ', ') FROM Opp_Eligible_Program oep JOIN Program p ON oep.program_id = p.program_id WHERE oep.opp_id = o.opp_id) AS program_name,
           (SELECT STRING_AGG(c.title, ', ') FROM Opp_Prereq_Course opc JOIN Course c ON opc.course_id = c.course_id WHERE opc.opp_id = o.opp_id) AS prerequisite_course,
           (SELECT STRING_AGG(s.name, ', ') FROM Opp_Skill os JOIN Skill s ON os.skill_id = s.skill_id WHERE os.opp_id = o.opp_id) AS skill_name,
           (SELECT STRING_AGG(olr.language_req, ', ') FROM Opp_Language_Req olr WHERE olr.opp_id = o.opp_id) AS language_req
    FROM Opportunity o
    LEFT JOIN Short_Program sp ON o.opp_id = sp.opp_id
    LEFT JOIN Mobility_Program mp ON o.opp_id = mp.opp_id
    LEFT JOIN Thesis_Topic tp ON o.opp_id = tp.opp_id
    WHERE o.opp_id = @opp_id
);

GO

