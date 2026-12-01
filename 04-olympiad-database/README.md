# Olympiad database: relational design and SQL analysis

![Stage progression, task time and scores by complexity](figures/key_plot.png)

**Course:** Database Systems, midterm project (individual work, April 2026), made runnable for this portfolio
**Code:** [`schema.sql`](schema.sql) (tables), [`data.sql`](data.sql) (sample data),
[`queries.sql`](queries.sql) (32 queries) and [`analysis.ipynb`](analysis.ipynb) (runs everything and makes the plots)

## Question
How can a multi-stage school olympiad (school → district → regional → final round) be stored
so that every student, task, juror score and prize can be queried reliably? And what does the
sample data show about how students progress and how hard the tasks are?

## Data
- **Source:** sample data I wrote for the project. It uses real names of schools, olympiads and subjects in
  Kazakhstan, and made-up participation and scores.
- **Size:** 13 tables and about 2,100 rows, including 109 schools, 120 teachers, 204 students,
  229 stage participations, 265 tasks, 324 submissions, 217 jury evaluations and 135 prizes.
- **One row** depends on the table. In `Submission`, for example, one row is one student's answer to one task.
- **Privacy:** names and emails of students, teachers and jurors are replaced with placeholders
  such as "Student 001" in this public version.

## Method
**Relational design in third normal form (3NF).** Each fact is stored once: a student's school is
in `Students`, the school's city is only in `School`, and so on. The normalization is documented
for every table (1NF → 2NF → 3NF).

```mermaid
erDiagram
    School ||--o{ Students : "attends"
    Teachers ||--o{ Students : "coaches"
    Olympiad ||--o{ OlympiadSubject : "offers"
    Subject ||--o{ OlympiadSubject : "is run in"
    OlympiadSubject ||--o{ Stage : "has rounds"
    OlympiadSubject ||--o{ Prize : "awards"
    Students ||--o{ Participation : "takes part"
    Stage ||--o{ Participation : "includes"
    Stage ||--o{ Task : "contains"
    Participation ||--o{ Submission : "submits"
    Task ||--o{ Submission : "answered by"
    Submission ||--o{ Evaluation : "graded in"
    Subject ||--o{ Jury : "judged by"
    Jury ||--o{ Evaluation : "gives"
```

**32 SQL queries**: filters, multi-table joins (up to 8 tables), aggregation with `GROUP BY` and
`HAVING`, correlated subqueries (`NOT EXISTS`), window functions (`RANK() OVER`), self-joins and
`CASE` buckets. The notebook runs all of them from Python (`sqlite3` and pandas).

**Corrections after review.** When I made the project runnable, several problems came up and were fixed. Each is
marked `FIX` in the code:
- The sample data had 7 submissions graded by two jurors, which broke `Evaluation.submission_id UNIQUE`.
  This is now `UNIQUE (submission_id, jury_id)`, and the missing foreign key was added.
- `Prize` referenced `stage_id`, but the data and queries used `os_id`. The schema now uses `os_id`.
- Queries used a `Result` table that was never created. It is now a **view** that computes total scores
  and ranks, because storing derived data would break 3NF.
- Fixed a wrong column name (`winner_rank`), a wrong alias, a non-existent `status` column, and
  a percentage that went above 100 % because scores are already on a 0–100 scale.
- Subject 19 was referenced but missing. It is added as a placeholder.

## Main result
All 32 queries run without errors, and the database has no foreign-key violations. In the sample data,
204 students enter the school round and 25 (12 %) reach the district round. Completion time rises
steadily with task complexity, from 6 minutes for easy tasks to 65 for expert tasks, but average
jury scores stay between 84 and 89. In a real olympiad that would mean scores are not
adjusted for difficulty.

A data-integrity query found a design gap: only **18 of 324** submissions are for a task from the
student's own stage. The schema does not enforce this rule. The fix is a composite foreign key or a trigger.

## What I learned
A schema can be in 3NF and still allow logically impossible rows. Business rules that span several tables need
their own constraints and check queries. I also learned that running the code end to end is the
only reliable test: half of the problems above were invisible in the PDF version of the project.

## Run it
```bash
sqlite3 olympiad.db ".read schema.sql" ".read data.sql" ".read queries.sql"
```
or run the notebook (`pip install -r ../requirements.txt`).
