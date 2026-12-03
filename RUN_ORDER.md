# Phase IV: how to run the scripts (honore_admin, PDB wed_29683_honore_riderlink_db)

Connect SQL Developer as **honore_admin** to the PDB (service `wed_29683_honore_riderlink_db`). Open each file and press **F5** (Run Script). Screenshot the Script Output after each step; the PDB name and the clock must be visible.

| Step | File | What to screenshot | Save as |
|---|---|---|---|
| 1 | `database/ddl/01_create_tables.sql` | the final list of 11 tables with tablespace RIDERLINK_DATA | `p4_01_tables.png` |
| 2 | `database/ddl/02_constraints.sql` | the constraint summary (all ENABLED / VALIDATED) | `p4_02_constraints.png` |
| 3 | `database/ddl/03_indexes.sql` | the index list with tablespace RIDERLINK_IDX | `p4_03_indexes.png` |
| 4 | `database/dml/05_staging_load.sql` (create table part) then import `data/raw/train_sample.csv` with the wizard (or run `05b_staging_inserts.sql`) | row count 3236 | `p4_05_staging.png` |
| 5 | `database/dml/06_clean.sql` | the cleaning log (rows changed per step) | `p4_06_clean.png` |
| 6 | `database/dml/07_load_tables.sql` | row counts of every table | `p4_07_load.png` |
| 7 | `database/ddl/04_views.sql` (after the data is loaded) | the view list | `p4_04_views.png` |
| 8 | `queries/q04_views.sql` | the result of each view | `p4_q04_views.png` |
| 9 | `database/tests/08_constraint_tests.sql` | every ORA- error, then the constraint status lists | `p4_08_constraint_tests_1.png` ... |
| 10 | `database/tests/09_cascade_tests.sql` | CASCADE, SET NULL, NO ACTION output | `p4_09_cascade.png` |
| 11 | `database/tests/10_validation.sql` | row counts, orphan checks, constraint status | `p4_10_validation.png` |
| 12 | `queries/q01_joins.sql`, `q02_group_by.sql`, `q03_subqueries.sql` | results | `p4_q01.png`, `p4_q02.png`, `p4_q03.png` |
| 13 | `queries/q05_index_plan.sql` | the plan BEFORE and AFTER the index | `p4_q05_plan_before.png`, `p4_q05_plan_after.png` |

If you need to start over: run `database/ddl/00_drop_all.sql` (it keeps the raw staging table).
