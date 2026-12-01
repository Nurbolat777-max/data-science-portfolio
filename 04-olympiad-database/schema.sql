-- Academic Olympiad Competition Management System
-- Author: Nurbolat Serikov (Database course, midterm project, April 2026)
--
-- Schema in third normal form (3NF). Written for SQLite; also valid PostgreSQL apart from
-- PRAGMA. Changes from the original submission are marked "FIX".

PRAGMA foreign_keys = ON;

CREATE TABLE School (
    school_id      INT PRIMARY KEY,
    name           VARCHAR NOT NULL,
    city           VARCHAR              -- city or region
);

CREATE TABLE Teachers (
    teacher_id     INT PRIMARY KEY,
    name           VARCHAR NOT NULL,
    length_of_work INT                  -- years of teaching experience
);

CREATE TABLE Olympiad (
    olympiad_id    INT PRIMARY KEY,
    name           VARCHAR NOT NULL,
    year           INT,
    format         VARCHAR              -- e.g. online / offline (not filled in the sample data)
);

CREATE TABLE Subject (
    subject_id     INT PRIMARY KEY,
    name           VARCHAR NOT NULL
);

-- Which subjects each olympiad runs, and how many stages each one has
CREATE TABLE OlympiadSubject (
    os_id          INT PRIMARY KEY,
    olympiad_id    INT NOT NULL REFERENCES Olympiad(olympiad_id),
    subject_id     INT NOT NULL REFERENCES Subject(subject_id),
    total_stages   INT NOT NULL
);

-- School round -> district round -> regional round -> final, per olympiad subject
CREATE TABLE Stage (
    stage_id       INT PRIMARY KEY,
    os_id          INT NOT NULL REFERENCES OlympiadSubject(os_id),
    stage_order    INT NOT NULL,
    level_name     VARCHAR NOT NULL,
    UNIQUE (os_id, stage_order)
);

CREATE TABLE Students (
    student_id     INT PRIMARY KEY,
    name           VARCHAR NOT NULL,
    email          VARCHAR,
    grade          INT,
    school_id      INT REFERENCES School(school_id),
    teacher_id     INT REFERENCES Teachers(teacher_id)
);

-- One row per student per stage they took part in
CREATE TABLE Participation (
    participation_id INT PRIMARY KEY,
    student_id     INT NOT NULL REFERENCES Students(student_id),
    stage_id       INT NOT NULL REFERENCES Stage(stage_id),
    UNIQUE (student_id, stage_id)
);

CREATE TABLE Task (
    task_id        INT PRIMARY KEY,
    complexity     VARCHAR,             -- Easy / Medium / Hard
    max_score      INT,
    stage_id       INT NOT NULL REFERENCES Stage(stage_id)
);

CREATE TABLE Submission (
    submission_id  INT PRIMARY KEY,
    participation_id INT NOT NULL REFERENCES Participation(participation_id),
    task_id        INT NOT NULL REFERENCES Task(task_id),
    completion_minutes INT
);

CREATE TABLE Jury (
    jury_id        INT PRIMARY KEY,
    name           VARCHAR(255) NOT NULL,
    subject_id     INT NOT NULL REFERENCES Subject(subject_id)
);

-- FIX: the original had "submission_id INT UNIQUE", but the sample data has 7 submissions
-- graded by two different jurors. A submission may now have several evaluations, each by a
-- different juror. FIX: added the missing foreign key to Submission.
CREATE TABLE Evaluation (
    evaluation_id  INT PRIMARY KEY,
    score          NUMERIC,
    comments       TEXT,
    submission_id  INT NOT NULL REFERENCES Submission(submission_id),
    jury_id        INT REFERENCES Jury(jury_id),
    UNIQUE (submission_id, jury_id)
);

-- FIX: the original table referenced stage_id, but the sample data and the queries
-- link prizes to an olympiad subject (os_id). rank = the place the prize is for.
CREATE TABLE Prize (
    prize_id       INT PRIMARY KEY,
    name           VARCHAR(255) NOT NULL,
    description    TEXT,
    rank           INT NOT NULL,
    os_id          INT REFERENCES OlympiadSubject(os_id)
);

-- FIX: several queries used a "Result" table that was never defined. It is derived data,
-- so it is a view, not a stored table (storing it would break 3NF): each participation's
-- total score and its rank among all participations in the same olympiad subject.
CREATE VIEW Result AS
WITH totals AS (
    SELECT p.participation_id, p.student_id, st.os_id, SUM(e.score) AS total_score
    FROM Participation p
    JOIN Stage st       ON p.stage_id = st.stage_id
    JOIN Submission sub ON sub.participation_id = p.participation_id
    JOIN Evaluation e   ON e.submission_id = sub.submission_id
    GROUP BY p.participation_id, p.student_id, st.os_id
)
SELECT participation_id, student_id, os_id, total_score,
       RANK() OVER (PARTITION BY os_id ORDER BY total_score DESC) AS rank
FROM totals;
