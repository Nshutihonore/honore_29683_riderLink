# Phase VI: how to run the scripts

Rule: **no INSERT, UPDATE or DELETE on Monday to Friday, nor on a public holiday of the upcoming month.** Protected tables: DELIVERY_ORDER (compound trigger), ORDER_ASSIGNMENT, RIDER, RESTAURANT (simple triggers).

Connect SQL Developer as **honore_admin** to the PDB `wed_29683_honore_riderlink_db`. Open each file, press **F5**, check the output, and take the screenshot (PDB name and clock visible).

| Step | File | Check | Screenshot name |
|---|---|---|---|
| 1 | `plsql/setup/20_phase6_setup.sql` | 2 tables created, 19 holidays | `p6_01_setup.png` |
| 2 | `plsql/triggers/21_test_clock_pkg.sql` | Package and Package Body compiled, No errors | `p6_02_clock.png` |
| 3 | `plsql/triggers/22_fn_holiday_name.sql`, `23_fn_check_restriction.sql` | Function compiled, No errors | `p6_03_functions.png` |
| 4 | `plsql/triggers/24_vw_upcoming_holidays.sql` | View created and the holidays of the next month | `p6_04_view.png` |
| 5 | `plsql/triggers/25_proc_log_dml_attempt.sql`, `26_proc_check_dml_rule.sql` | Procedure compiled, No errors | `p6_05_procs.png` |
| 6 | `plsql/triggers/27_trg_delivery_order_rule.sql` (compound) | Trigger compiled, No errors | `p6_06_compound.png` |
| 7 | `plsql/triggers/28`, `29`, `30` (3 simple triggers) | Trigger compiled, No errors each | `p6_07_simple.png` |
| 8 | `plsql/security/31_security_roles_users.sql` | roles, users, grants listed | `p6_08_security.png` |
| 9 | `plsql/security/32_proc_search_riders.sql` | Procedure compiled | `p6_09_search.png` |
| 10 | `plsql/setup/98_verify_phase6_compilation.sql` | all VALID, 4 triggers ENABLED, USER_ERRORS empty | `p6_10_compile.png` |
| 11 | `tests/20_test_rule_function.sql` | all H- rows PASS | `p6_11_function_tests.png` |
| 12 | `tests/21_test_rule_triggers.sql` | all R- rows PASS | `p6_12_trigger_tests_1.png`, `_2.png` |
| 13 | `tests/22_test_security_injection.sql` | all S- rows PASS | `p6_13_injection.png` |
| 14 | `tests/23_test_privileges_dispatcher.sql` (log in as DISPATCHER_USER) | D-1 to D-6 PASS in Dbms Output | `p6_14_dispatcher.png` |
| 15 | `tests/24_test_privileges_reader.sql` (log in as READER_USER) | U-1 to U-5 PASS in Dbms Output | `p6_15_reader.png` |
| 16 | `tests/25_trace_tx1_bulk.sql`, then `tests/26_trace_tx2_rowbyrow.sql` (each in its own worksheet) | the trace file path | `p6_16_trace_tx1.png`, `p6_16_trace_tx2.png` |
| 17 | TKPROF on both trace files (see below) | two text reports | `p6_17_tkprof_tx1.png`, `p6_17_tkprof_tx2.png` |
| 18 | `tests/27_trace_audit_compare.sql` | 1 audit row for tx 1, 200 for tx 2 | `p6_18_audit_compare.png` |
| 19 | `queries/q06`, `q07`, `q08` | the audit log with user names, ALLOWED and DENIED | `p6_19_audit_1.png` to `_3.png` |
| 20 | `tests/16_test_cleanup_and_results.sql` (Phase V file) | totals now include the H-, R- and S- tests | `p6_20_all_results.png` |

## New users to connect with (step 14 and 15)
Create two new connections in SQL Developer (green plus): same host, port and service name as `wed_29683_honore_riderlink_db`:
- `DISPATCHER_USER` / the password you typed when you ran script 31
- `READER_USER` / the password you typed when you ran script 31

## TKPROF (step 17)
1. After script 25 or 26, copy the `TRACE_FILE` path it prints (it ends in `RL_TX1_BULK.trc` or `RL_TX2_ROWS.trc`). The database runs on the computer where Oracle is installed, so run the next commands there.
2. Open **Command Prompt** and run (replace the paths):
```
tkprof "C:\path\to\trace\file_RL_TX1_BULK.trc" "C:\path\to\tx1_bulk_tkprof.txt" sys=no sort=prsela,exeela,fchela waits=yes
tkprof "C:\path\to\trace\file_RL_TX2_ROWS.trc" "C:\path\to\tx2_rowbyrow_tkprof.txt" sys=no sort=prsela,exeela,fchela waits=yes
```
3. If `tkprof` is not found, run it from the Oracle `bin` folder (the folder that holds `sqlplus.exe`).
4. Open the two `.txt` files and screenshot the part with the `INSERT` and the table of Parse / Execute / Fetch (count, cpu, elapsed). Put the two `.txt` files in `trace/` in the repository.

## Notes
- **Testing the date.** The tests use `test_clock_pkg.set_date(...)` to pretend it is a Saturday, a Monday or a holiday, in the test session only. Each test script sets the date it needs and resets it at the end. Only honore_admin can use it.
- **Phase V scripts on a weekday.** From now on, anything that changes DELIVERY_ORDER, ORDER_ASSIGNMENT, RIDER or RESTAURANT is refused Monday to Friday, including the Phase V tests and `proc_test_cleanup`. To re-run them, first run `EXEC test_clock_pkg.set_date(DATE '2026-12-12');` in the same worksheet, and `EXEC test_clock_pkg.clear_date;` afterwards.
- Test orders use the point -1.9441, 30.0619 and are deleted by the scripts.
