-- Query demonstrations for the Olympiad database (32 queries)
-- Run:  sqlite3 olympiad.db ".read schema.sql" ".read data.sql" ".read queries.sql"
-- Lines marked FIX were corrected so that every query runs against the schema.

-- SECTION 1: BASIC SELECT QUERIES
-- Q1: List all schools in Almaty region
-- Shows all schools from a specific region
SELECT name, city FROM School WHERE city = 'Алматинская область';

-- Q2: Get all students in grade 11
-- Useful for grade-level analysis
SELECT name, grade, email FROM Students WHERE grade = 11;

-- Q3: Show all mathematics olympiads
-- Filter by subject
SELECT o.name, o.year FROM Olympiad o
JOIN OlympiadSubject os ON o.olympiad_id = os.olympiad_id
JOIN Subject s ON os.subject_id = s.subject_id
WHERE s.name = 'Математика';

-- Q4: List all jury members for Physics
-- Find judges by subject
SELECT j.name FROM Jury j
JOIN Subject s ON j.subject_id = s.subject_id
WHERE s.name = 'Физика';

-- Q5: Show all prizes for 1st place winners
-- Filter prizes by rank
SELECT name, description FROM Prize WHERE rank = 1;  -- FIX: column is called rank

-- SECTION 2: JOIN AND AGGREGATION QUERIES
-- Q6: List students with their school and teacher
-- 3-table JOIN to show complete student information
SELECT s.name AS student_name, sc.name AS school_name, t.name AS teacher_name
FROM Students s
JOIN School sc ON s.school_id = sc.school_id
LEFT JOIN Teachers t ON s.teacher_id = t.teacher_id
LIMIT 20;

-- Q7: Show all submissions with task details and scores
-- 4-table JOIN for complete submission audit trail
SELECT sub.submission_id, s.name AS student_name, t.complexity,
       t.max_score, e.score, e.comments
FROM Submission sub
JOIN Participation p ON sub.participation_id = p.participation_id
JOIN Students s ON p.student_id = s.student_id
JOIN Task t ON sub.task_id = t.task_id
LEFT JOIN Evaluation e ON sub.submission_id = e.submission_id
LIMIT 30;

-- Q8: Students with their stage progression
-- Shows which stage each student reached
SELECT s.name, st.level_name, st.stage_order
FROM Students s
JOIN Participation p ON s.student_id = p.student_id
JOIN Stage st ON p.stage_id = st.stage_id
ORDER BY s.name, st.stage_order;

-- Q9: Olympiad winners with their prizes
-- Complete prize distribution report
SELECT o.name AS olympiad_name, subj.name AS subject,
       s.name AS student_name, pr.name AS prize_name  -- FIX: alias pr, not p
FROM Prize pr
JOIN OlympiadSubject os ON pr.os_id = os.os_id
JOIN Olympiad o ON os.olympiad_id = o.olympiad_id
JOIN Subject subj ON os.subject_id = subj.subject_id
JOIN Result r ON r.os_id = os.os_id AND r.rank = pr.rank
JOIN Students s ON r.student_id = s.student_id
LIMIT 20;

-- Q10: Teachers with their students' average scores
-- Teacher performance analysis
SELECT t.name AS teacher_name, AVG(e.score) AS avg_student_score
FROM Teachers t
JOIN Students s ON t.teacher_id = s.teacher_id
JOIN Participation p ON s.student_id = p.student_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
GROUP BY t.teacher_id, t.name
ORDER BY avg_student_score DESC;

-- Q11: Jury members with number of evaluations they've done
-- Workload distribution among judges
SELECT j.name, COUNT(e.evaluation_id) AS evaluations_done
FROM Jury j
LEFT JOIN Evaluation e ON j.jury_id = e.jury_id
GROUP BY j.jury_id, j.name
ORDER BY evaluations_done DESC;

-- Q12: Average score per subject (finding hardest/easiest subject)
SELECT sub.name AS subject_name, AVG(e.score) AS avg_score,
       MIN(e.score) AS min_score, MAX(e.score) AS max_score
FROM Evaluation e
JOIN Submission subq ON e.submission_id = subq.submission_id
JOIN Task t ON subq.task_id = t.task_id
JOIN Stage st ON t.stage_id = st.stage_id
JOIN OlympiadSubject os ON st.os_id = os.os_id
JOIN Subject sub ON os.subject_id = sub.subject_id
GROUP BY sub.name
ORDER BY avg_score;

-- Q13: Total students per school
-- School participation statistics
SELECT sc.name, COUNT(s.student_id) AS total_students
FROM School sc
LEFT JOIN Students s ON sc.school_id = s.school_id
GROUP BY sc.school_id, sc.name
ORDER BY total_students DESC
LIMIT 15;

-- Q14: Stage completion rates
-- Shows how many students advanced through each stage
SELECT st.level_name, COUNT(DISTINCT p.student_id) AS students_count
FROM Stage st
LEFT JOIN Participation p ON st.stage_id = p.stage_id
GROUP BY st.stage_id, st.level_name
ORDER BY st.stage_id;

-- Q15: Average completion time per task complexity
-- Performance analysis by difficulty
SELECT t.complexity, AVG(sub.completion_minutes) AS avg_time_minutes
FROM Task t
JOIN Submission sub ON t.task_id = sub.task_id
GROUP BY t.complexity
ORDER BY avg_time_minutes;

-- Q16: Number of prizes per olympiad
-- Prize distribution summary
SELECT o.name, COUNT(pr.prize_id) AS total_prizes
FROM Olympiad o
JOIN OlympiadSubject os ON o.olympiad_id = os.olympiad_id
JOIN Prize pr ON os.os_id = pr.os_id
GROUP BY o.olympiad_id, o.name
ORDER BY total_prizes DESC;

-- Q17: Student participation count distribution
-- How many olympiads each student participates in
SELECT student_name, participation_count,
       CASE
           WHEN participation_count = 1 THEN 'Beginner'
           WHEN participation_count <= 3 THEN 'Regular'
           ELSE 'Experienced'
       END AS experience_level
FROM (
    SELECT s.name AS student_name, COUNT(p.participation_id) AS participation_count
    FROM Students s
    JOIN Participation p ON s.student_id = p.student_id
    GROUP BY s.student_id, s.name
) subq
ORDER BY participation_count DESC;

-- Q18: Total score per student per olympiad
-- Leaderboard preparation
SELECT s.name, o.name AS olympiad_name, SUM(e.score) AS total_score
FROM Students s
JOIN Participation p ON s.student_id = p.student_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
JOIN Stage st ON p.stage_id = st.stage_id
JOIN OlympiadSubject os ON st.os_id = os.os_id
JOIN Olympiad o ON os.olympiad_id = o.olympiad_id
GROUP BY s.student_id, s.name, o.olympiad_id, o.name
ORDER BY o.name, total_score DESC;

-- Q19: Average teacher experience per school
-- Teacher quality analysis
SELECT sc.name AS school_name, AVG(t.length_of_work) AS avg_teacher_experience
FROM School sc
JOIN Students s ON sc.school_id = s.school_id
JOIN Teachers t ON s.teacher_id = t.teacher_id
GROUP BY sc.school_id, sc.name
ORDER BY avg_teacher_experience DESC;

-- SECTION 3: SUBQUERIES (including correlated)
-- Q20: Students who scored above average in their olympiad
-- Correlated subquery example
SELECT s.name AS student_name, o.name AS olympiad_name, r.total_score
FROM Result r
JOIN Participation p ON r.participation_id = p.participation_id
JOIN Students s ON p.student_id = s.student_id
JOIN Stage st ON p.stage_id = st.stage_id
JOIN OlympiadSubject os ON st.os_id = os.os_id
JOIN Olympiad o ON os.olympiad_id = o.olympiad_id
WHERE r.total_score > (
    SELECT AVG(r2.total_score)
    FROM Result r2
    JOIN Participation p2 ON r2.participation_id = p2.participation_id
    JOIN Stage st2 ON p2.stage_id = st2.stage_id
    JOIN OlympiadSubject os2 ON st2.os_id = os2.os_id
    WHERE os2.olympiad_id = os.olympiad_id
);

-- Q21: Students who solved ALL tasks in a stage (using NOT EXISTS)
-- Correlated subquery with NOT EXISTS
SELECT s.name AS student_name, st.level_name AS stage_name
FROM Students s
JOIN Participation p ON s.student_id = p.student_id
JOIN Stage st ON p.stage_id = st.stage_id
WHERE NOT EXISTS (
    SELECT t.task_id
    FROM Task t
    WHERE t.stage_id = st.stage_id
    AND NOT EXISTS (
        SELECT 1
        FROM Submission sub
        WHERE sub.task_id = t.task_id
        AND sub.participation_id = p.participation_id  -- FIX: no status column; a row means submitted
    )
);

-- Q22: Teachers whose students have above-average scores
-- Subquery in WHERE clause
SELECT DISTINCT t.name AS teacher_name, AVG(e.score) AS avg_student_score
FROM Teachers t
JOIN Students s ON t.teacher_id = s.teacher_id
JOIN Participation p ON s.student_id = p.student_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
GROUP BY t.teacher_id, t.name
HAVING AVG(e.score) > (
    SELECT AVG(score) FROM Evaluation
);

-- Q23: Subjects that have prizes worth more than 500,000 KZT
-- Subquery in IN clause
SELECT DISTINCT s.name AS subject_name
FROM Subject s
WHERE s.subject_id IN (
    SELECT os.subject_id
    FROM OlympiadSubject os
    JOIN Prize p ON os.os_id = p.os_id
    WHERE p.name LIKE '%000%' OR p.description LIKE '%000%'
);

-- SECTION 4: RANKINGS
-- Q24: Top 10 students by total score across all olympiads
-- JOIN + aggregation + ranking
SELECT s.name, SUM(e.score) AS total_score, COUNT(DISTINCT o.olympiad_id) AS olympiads_participated
FROM Students s
JOIN Participation p ON s.student_id = p.student_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
JOIN Stage st ON p.stage_id = st.stage_id
JOIN OlympiadSubject os ON st.os_id = os.os_id
JOIN Olympiad o ON os.olympiad_id = o.olympiad_id
GROUP BY s.student_id, s.name
ORDER BY total_score DESC
LIMIT 10;

-- Q25: Best performing school per subject
-- Complex JOIN with aggregation and ranking
SELECT subject_name, school_name, avg_score, rank
FROM (
    SELECT
        subj.name AS subject_name,
        sc.name AS school_name,
        AVG(e.score) AS avg_score,
        RANK() OVER (PARTITION BY subj.subject_id ORDER BY AVG(e.score) DESC) as rank
    FROM Subject subj
    JOIN OlympiadSubject os ON subj.subject_id = os.subject_id
    JOIN Stage st ON os.os_id = st.os_id
    JOIN Participation p ON st.stage_id = p.stage_id
    JOIN Students s ON p.student_id = s.student_id
    JOIN School sc ON s.school_id = sc.school_id
    JOIN Submission sub ON p.participation_id = sub.participation_id
    JOIN Evaluation e ON sub.submission_id = e.submission_id
    GROUP BY subj.subject_id, subj.name, sc.school_id, sc.name
) ranked
WHERE rank = 1
ORDER BY subject_name;

-- SECTION 5: ADVANCED ANALYTICAL QUERIES
-- Q26: Students who improved their score from stage to stage
-- Self-join to track progress
SELECT s.name, st1.level_name AS stage1, e1.score AS score1,
       st2.level_name AS stage2, e2.score AS score2,
       (e2.score - e1.score) AS improvement
FROM Students s
JOIN Participation p1 ON s.student_id = p1.student_id
JOIN Stage st1 ON p1.stage_id = st1.stage_id
JOIN Submission sub1 ON p1.participation_id = sub1.participation_id
JOIN Evaluation e1 ON sub1.submission_id = e1.submission_id
JOIN Participation p2 ON s.student_id = p2.student_id
JOIN Stage st2 ON p2.stage_id = st2.stage_id
JOIN Submission sub2 ON p2.participation_id = sub2.participation_id
JOIN Evaluation e2 ON sub2.submission_id = e2.submission_id
WHERE st1.stage_order = 1 AND st2.stage_order = 2
  AND st1.os_id = st2.os_id
  AND e2.score > e1.score
ORDER BY improvement DESC;

-- Q27: Most challenging tasks (lowest average score)
-- Task difficulty analysis
-- FIX: Evaluation.score is already on a 0-100 scale for every task, so dividing it by
-- max_score gave values above 100 %. Rank by the average score directly.
SELECT t.task_id, t.complexity, AVG(e.score) AS avg_score, COUNT(*) AS evaluations
FROM Task t
JOIN Submission sub ON t.task_id = sub.task_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
GROUP BY t.task_id, t.complexity
ORDER BY avg_score
LIMIT 10;

-- Q28: Teacher impact analysis (students' average score vs teacher experience)
-- Correlation between teacher experience and student performance
SELECT
    CASE
        WHEN t.length_of_work < 5 THEN 'Junior (0-4 years)'
        WHEN t.length_of_work < 10 THEN 'Mid (5-9 years)'
        WHEN t.length_of_work < 20 THEN 'Senior (10-19 years)'
        ELSE 'Veteran (20+ years)'
    END AS experience_level,
    COUNT(DISTINCT s.student_id) AS student_count,
    AVG(e.score) AS avg_student_score
FROM Teachers t
JOIN Students s ON t.teacher_id = s.teacher_id
JOIN Participation p ON s.student_id = p.student_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
GROUP BY experience_level
ORDER BY avg_student_score DESC;

-- Q29: Olympiad difficulty ranking (based on average scores)
-- Compare olympiads by difficulty
SELECT o.name, o.year, AVG(e.score) AS avg_score,
       COUNT(DISTINCT p.student_id) AS participant_count
FROM Olympiad o
JOIN OlympiadSubject os ON o.olympiad_id = os.olympiad_id
JOIN Stage st ON os.os_id = st.os_id
JOIN Participation p ON st.stage_id = p.stage_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
GROUP BY o.olympiad_id, o.name, o.year
ORDER BY avg_score;

-- Q30: Medal distribution by school
-- School performance summary
SELECT sc.name,
       SUM(CASE WHEN r.rank = 1 THEN 1 ELSE 0 END) AS gold_medals,
       SUM(CASE WHEN r.rank = 2 THEN 1 ELSE 0 END) AS silver_medals,
       SUM(CASE WHEN r.rank = 3 THEN 1 ELSE 0 END) AS bronze_medals
FROM School sc
JOIN Students s ON sc.school_id = s.school_id
JOIN Participation p ON s.student_id = p.student_id
JOIN Result r ON p.participation_id = r.participation_id
WHERE r.rank <= 3
GROUP BY sc.school_id, sc.name
ORDER BY gold_medals DESC, silver_medals DESC;

-- SECTION 6: TRENDS AND COMPARISONS
-- Q31: Year-over-year performance trend for top schools
-- Temporal analysis
SELECT sc.name, o.year, AVG(e.score) AS avg_score
FROM School sc
JOIN Students s ON sc.school_id = s.school_id
JOIN Participation p ON s.student_id = p.student_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
JOIN Stage st ON p.stage_id = st.stage_id
JOIN OlympiadSubject os ON st.os_id = os.os_id
JOIN Olympiad o ON os.olympiad_id = o.olympiad_id

WHERE sc.school_id IN (
    SELECT school_id FROM Students GROUP BY school_id ORDER BY COUNT(*) DESC LIMIT 5
)
GROUP BY sc.school_id, sc.name, o.year
ORDER BY sc.name, o.year;

-- Q32: City vs regional school performance comparison
-- Urban vs rural analysis
SELECT
    CASE
        WHEN sc.city LIKE '%г.%' OR sc.city LIKE '%city%' THEN 'Urban'
        ELSE 'Regional'
    END AS school_type,
    AVG(e.score) AS avg_score,
    COUNT(DISTINCT s.student_id) AS student_count
FROM School sc
JOIN Students s ON sc.school_id = s.school_id
JOIN Participation p ON s.student_id = p.student_id
JOIN Submission sub ON p.participation_id = sub.participation_id
JOIN Evaluation e ON sub.submission_id = e.submission_id
GROUP BY school_type;
