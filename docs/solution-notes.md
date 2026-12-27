# Solution notes

## Running the solution

Run `sql/00_setup_and_load.sql`, then `sql/01_analysis.sql` in MySQL 8.0. The analysis file includes one labeled block for each requested task. For task 15, the first `EXPLAIN` is the baseline and the second runs after the index is created. Optimizer output depends on the MySQL version and statistics; with only 19 employees, MySQL may still choose a table scan. The index is nevertheless defined on the searched column and becomes useful as the table grows.

## Assignment interpretation

- Task 4 uses three separate rating filters, with the middle band inclusive (`BETWEEN 2 AND 4`).
- Task 5 counts direct reports per manager. The president appears as a manager because employees report to the president.
- Task 7 uses a window function to show each employee's rating beside that department's maximum while retaining all employee rows.
- Task 13 uses a stored function for the Data Science role standard, compares the expected role with the recorded role, and shows the employee's project where available. The ranges overlap in the brief; the function resolves that by checking upper bounds in ascending order.
- Task 15 uses a regular index on `FIRST_NAME`, without a prefix, so equality lookups can use the full value.
- Task 16 returns the per-employee bonus using `salary × 0.05 × rating`.

Task 14's index creation is a one-time DDL change. If rerunning that block, first remove the existing index with `DROP INDEX idx_emp_first_name ON emp_record_table;`, then rerun the baseline plan, index creation, and post-index plan.

## Submission output

The course brief requests screenshots of query output in a Word document. Execute the analysis blocks in MySQL Workbench, capture each result grid and both task 15 execution plans, and place them after their corresponding SQL blocks in the submission document. Result values should come from the imported dataset, not fabricated examples.
