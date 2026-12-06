# Phase V: how to run the scripts (honore_admin, PDB wed_29683_honore_riderlink_db)

Connect SQL Developer as **honore_admin** to the PDB. Open each file, press **F5** (Run Script), check the Script Output has no errors, and take the screenshot named in the last column (the PDB name and the clock must be visible). Run them in this order; the numbers are the order.

| Step | File | Check | Screenshot name |
|---|---|---|---|
| 1 | `plsql/setup/00_phase5_setup.sql` | 2 tables, 6 settings | `p5_00_setup.png` |
| 2 | `plsql/packages/01_dispatch_pkg_spec.sql` | "Package created" | `p5_01_pkg_spec.png` |
| 3 | `plsql/functions/02_fn_get_config.sql` to `06_fn_rider_can_accept.sql` (5 files) | each "Function created", no errors | `p5_02_functions.png` |
| 4 | `plsql/procedures/07_proc_log_denied.sql` to `11_proc_reassign_order.sql` (5 files) | each "Procedure created", no errors | `p5_03_procedures.png` |
| 5 | `plsql/packages/12_dispatch_pkg_body.sql` | "Package Body created" | `p5_04_pkg_body.png` |
| 6 | `plsql/setup/99_verify_compilation.sql` | all VALID, USER_ERRORS empty, verdict line | `p5_99_compile.png` |
| 7 | `plsql/analytics/13_w1_rank_riders_by_city.sql` | rows returned | `p5_13_w1.png` |
| 8 | `plsql/analytics/14_w2_daily_trend_lag_lead.sql` | one row per day | `p5_14_w2.png` |
| 9 | `plsql/analytics/15_w3_running_total_moving_avg.sql` | running total ends at 3236 | `p5_15_w3.png` |
| 10 | `plsql/analytics/16_w4_rider_workload_quartiles.sql` | 100 riders in 4 quartiles | `p5_16_w4.png` |
| 11 | `tests/11_test_setup.sql` | table and 2 procedures created | `p5_t11_setup.png` |
| 12 | `tests/12_test_functions.sql` | all F- rows PASS | `p5_t12_functions.png` |
| 13 | `tests/13_test_procedures.sql` | all P- rows PASS | `p5_t13_procedures.png` |
| 14 | `tests/14_test_package.sql` | all K- rows PASS (Dbms Output shows the report) | `p5_t14_package.png`, `p5_t14_report.png` |
| 15 | `tests/15_test_transactions.sql` | all T- rows PASS | `p5_t15_transactions.png` |
| 16 | `tests/16_test_cleanup_and_results.sql` | 87 tests, 0 FAIL, 0 test orders left | `p5_t16_results_1.png`, `p5_t16_results_2.png` |

Notes
- Run the scripts one at a time. Scripts 12 to 15 must follow 11, and Phase IV must already be loaded.
- Tests 13 and 15 register test orders at the point -1.9441, 30.0619 (central Kigali). Script 16 deletes them, so the Phase IV data is left as it was.
- If a script shows "Warning: compiled with errors", run `SHOW ERRORS` and send me the text.

Where files go in the repository: `plsql/README.md`, `plsql/setup/`, `plsql/functions/`, `plsql/procedures/`, `plsql/packages/`, `plsql/analytics/`, `tests/`, `screenshots/` (add the `p5_` images), and this file at the repository root.
