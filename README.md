# RISE - Educational Demo Stock Trading and AI Learning Platform

DBMS project by Shivansh Singla (2510992681, G11).

## Reports

- [2510992681_Rise.pdf](2510992681_Rise.pdf): all four phases in one file
- Phase 1: [Shivansh_2510992681.pdf](Shivansh_2510992681.pdf) (problem, scope, entities, business rules)
- Phase 2: [RISE_Phase2_2510992681.pdf](RISE_Phase2_2510992681.pdf) (ER model and tables)
- Phase 3: [RISE_Phase3_2510992681.pdf](RISE_Phase3_2510992681.pdf) (normalization to BCNF, MySQL tables, joins)
- Phase 4: [RISE_Phase4_2510992681.pdf](RISE_Phase4_2510992681.pdf) (cursors, procedures, functions, triggers)

## SQL code (MySQL 8)

| File | What it has |
|---|---|
| [sql/RISE_full_code.sql](sql/RISE_full_code.sql) | All code below in one file |
| [sql/01_create.sql](sql/01_create.sql) | Database and 12 tables with constraints |
| [sql/02_insert.sql](sql/02_insert.sql) | Sample data |
| [sql/03_verify.sql](sql/03_verify.sql) | Join queries and constraint tests |
| [sql/04_programs.sql](sql/04_programs.sql) | 2 cursors, 2 procedures, 2 functions, 2 triggers |
| [sql/05_run.sql](sql/05_run.sql) | Calls that test the programs |

Run everything:

```
mysql -u root -p --force < sql/RISE_full_code.sql
```

`--force` is needed because some test statements fail on purpose to show the constraints and error handling.

## Other folders

| Folder | What it has |
|---|---|
| [diagrams/](diagrams) | Phase 2 ER diagrams (draw.io source and PNG) |
| [screenshots/](screenshots) | MySQL output screenshots used in Phase 3 and 4 |
| [tools/](tools) | Scripts that draw the diagrams, capture screenshots, join the SQL files and build the reports |
| [sql/run_full.bat](sql/run_full.bat) | Runs the full SQL file on a local MySQL server on Windows |
