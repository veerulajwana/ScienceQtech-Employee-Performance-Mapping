# ScienceQtech Employee Performance Mapping

MySQL 8.0 project for the course end project. It imports the three supplied CSV datasets, defines the relational model, and implements all 16 required analyses.

## Project files

- `data/` — the source CSV datasets used by this project.
- `sql/00_setup_and_load.sql` — creates the `employee` database and tables, loads the CSVs, normalizes the source `NA` project value, then adds integrity constraints.
- `sql/01_analysis.sql` — the 16 numbered assignment queries and reusable stored function/procedure.
- `docs/erd.md` — entity relationship diagram and relationship notes.
- `docs/solution-notes.md` — decisions and run instructions for the result document.
- `ScienceQtech_All_Tasks.pptx` — presentation with the ER diagram and all 16 assignment tasks, including the EXPLAIN/index section.

## Run it in MySQL Workbench

1. Use MySQL Server 8.0 and open this folder as the working directory.
2. In MySQL Workbench, enable **Edit → Preferences → SQL Editor → Enable LOAD DATA LOCAL INFILE** if needed. The server and client must both permit local infile.
3. Open and execute `sql/00_setup_and_load.sql`. The `LOAD DATA LOCAL INFILE` paths are relative to the client working directory, so set Workbench's local infile base directory to this project folder. Alternatively, replace each relative path with its absolute path.
4. Open and execute `sql/01_analysis.sql`. The script is divided into numbered tasks; run the complete script or execute individual sections.
5. Review the result grids and the before/after `EXPLAIN` for task 15. Save screenshots of the result grids in the course's requested Word submission.

The setup script is intended for a fresh project database. It uses `CREATE DATABASE IF NOT EXISTS`; if tables already exist, remove them or use a fresh schema before loading, otherwise duplicate primary keys will be rejected. Do not run it against a production database.

## Data provenance and interpretation

The brief names three course-resource CSVs but did not include those CSVs alongside the PDF. The project uses the matching public ScienceQtech course dataset files, preserved under `data/`; provenance is recorded in [data/README.md](data/README.md). The dataset has 19 employee rows, 13 Data Science team rows, and 6 project rows.

The source contains `PROJ_ID = 'NA'` for one employee, so the import converts it to SQL `NULL` before adding the project foreign key. The employee table is loaded before its self-referencing manager foreign key is added, because source rows are not ordered by manager. The experience bands in the brief overlap at 2, 5, 10, and 12 years. Task 13 applies them in ascending order with inclusive upper bounds (`<=2`, `<=5`, `<=10`, `<=12`, `<=16`) so every experience maps to one role.

The PDF asks for a Word document with screenshots. This repository contains the runnable SQL and the data needed to produce authentic MySQL result grids; screenshots must be captured in the user's MySQL Workbench environment after execution.

The PowerPoint includes CSV-backed result previews, clearly labeled as previews rather than MySQL screenshots. Replace them with MySQL Workbench captures before presenting them as database output. The EXPLAIN/index slide calls out the optimizer-dependent plan after index creation. The source used to generate the deck is `tools/create_all_tasks_pptx.ps1`; per-slide preview images are in `docs/task-previews/`.
