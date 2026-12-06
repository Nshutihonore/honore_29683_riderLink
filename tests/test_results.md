# Test catalogue and recorded results

Every test is stored in the table `TEST_RESULT` with its expected and actual value; PASS means they are equal. The script `tests/16_test_cleanup_and_results.sql` prints the full log. The screenshots `p5_*` in `screenshots/` are the recorded results.

Columns: **Expected** is what the test must give. **Actual** is copied from the `TEST_RESULT` screenshot after the run. `ORA-2000x` codes are the application errors listed in `plsql/README.md`.

| ID | Subprogram | Category | What is tested | Expected | Actual (from screenshot) |
|---|---|---|---|---|---|
| F-N1 | `fn_get_config` | NORMAL | late threshold setting is 35 | 35 |  |
| F-N2 | `fn_get_vehicle_capacity` | NORMAL | motorcycle capacity is 3 | 3 |  |
| F-N3 | `fn_get_vehicle_capacity` | NORMAL | bicycle capacity is 1 | 1 |  |
| F-N4 | `fn_get_active_load` | NORMAL | rider with only delivered orders has load 0 | 0 |  |
| F-N5 | `fn_is_valid_order_code` | NORMAL | 0x4607 is a valid order code | Y |  |
| F-N6 | `fn_rider_can_accept` | NORMAL | free rider can accept on a motorcycle | Y |  |
| F-E1 | `fn_get_config` | EDGE | setting name is not case sensitive | 35 |  |
| F-E2 | `fn_is_valid_order_code` | EDGE | 0x with no digits is not valid | N |  |
| F-E3 | `fn_is_valid_order_code` | EDGE | 12 characters = exact column length is valid | Y |  |
| F-E4 | `fn_is_valid_order_code` | EDGE | 13 characters = one more than the column allows | N |  |
| F-E5 | `fn_is_valid_order_code` | EDGE | lower-case hexadecimal is valid | Y |  |
| F-E6 | `fn_is_valid_order_code` | EDGE | a non-hex letter (G) is not valid | N |  |
| F-E7 | `fn_rider_can_accept` | EDGE | load 0 is below bicycle capacity 1, so Y | Y |  |
| F-I1 | `fn_is_valid_order_code` | INVALID | NULL code answers N (no error) | N |  |
| F-I2 | `fn_get_config` | INVALID | unknown setting name | ORA-20008 |  |
| F-I3 | `fn_get_config` | INVALID | empty setting name | ORA-20005 |  |
| F-I4 | `fn_get_vehicle_capacity` | INVALID | vehicle type that does not exist | ORA-20007 |  |
| F-I5 | `fn_get_vehicle_capacity` | INVALID | empty vehicle type | ORA-20005 |  |
| F-I6 | `fn_get_active_load` | INVALID | rider that does not exist | ORA-20003 |  |
| F-I7 | `fn_get_active_load` | INVALID | empty rider | ORA-20005 |  |
| F-I8 | `fn_rider_can_accept` | INVALID | unknown rider | ORA-20003 |  |
| F-I9 | `fn_rider_can_accept` | INVALID | unknown vehicle type | ORA-20007 |  |
| P-N1 | `proc_register_order` | NORMAL | valid order: code is valid and status is NEW | Y\|NEW |  |
| P-N2 | `proc_assign_rider` | NORMAL | assign to a free rider: load 1, order ASSIGNED, one ALLOWED audit row | OK:1\|ASSIGNED\|1 |  |
| P-N3 | `proc_complete_delivery` | NORMAL | minutes left NULL: calculated (at least 1) and returned in the IN OUT parameter; order DELIVERED | OK:1\|DELIVERED |  |
| P-N4 | `proc_assign_rider` | NORMAL | after delivery the rider is free again: load is 1, not 2 | OK:1 |  |
| P-N5 | `proc_complete_delivery` | NORMAL | minutes 30 and rating 4.5 are stored | OK:30\|4.5\|DELIVERED |  |
| P-E1 | `proc_assign_rider` | EDGE | bicycle capacity is 1: the first order is accepted | OK:1 |  |
| P-E2 | `proc_assign_rider` | EDGE | second order for the same bicycle rider: refused (load = capacity) | ORA-20001 |  |
| P-E3 | `proc_assign_rider` | EDGE | refused order stays NEW with no assignment | NEW\|0 |  |
| P-E4 | `proc_log_denied` | EDGE | the refusal is recorded in AUDIT_LOG (survives the rollback) | 1 |  |
| P-E5 | `fn_rider_can_accept` | EDGE | rider at exactly capacity answers N | N |  |
| P-E6 | `proc_complete_delivery` | EDGE | 0 minutes is below the minimum | ORA-20005 |  |
| P-E7 | `proc_complete_delivery` | EDGE | negative minutes | ORA-20005 |  |
| P-E8 | `proc_complete_delivery` | EDGE | 181 minutes is above the limit of 180 | ORA-20005 |  |
| P-E9 | `proc_complete_delivery` | EDGE | 180 minutes is exactly the limit and is accepted | OK:180 |  |
| P-E10 | `proc_assign_rider` | EDGE | after the first order is delivered the same rider can take the next one | OK:1 |  |
| P-E11 | `proc_complete_delivery` | EDGE | 1 minute is exactly the minimum and is accepted | OK:1 |  |
| P-I1 | `proc_register_order` | INVALID | restaurant does not exist | ORA-20009 |  |
| P-I2 | `proc_register_order` | INVALID | restaurant is NULL | ORA-20005 |  |
| P-I3 | `proc_register_order` | INVALID | latitude 91 is out of range | ORA-20005 |  |
| P-I4 | `proc_register_order` | INVALID | festival flag X is not Y or N | ORA-20005 |  |
| P-I5 | `proc_register_order` | INVALID | order type does not exist | ORA-20009 |  |
| P-I6 | `proc_assign_rider` | INVALID | order code is valid but the order does not exist | ORA-20002 |  |
| P-I7 | `proc_assign_rider` | INVALID | order code has the wrong format | ORA-20005 |  |
| P-I8 | `proc_assign_rider` | INVALID | rider does not exist | ORA-20003 |  |
| P-I9 | `proc_assign_rider` | INVALID | vehicle type does not exist | ORA-20007 |  |
| P-I10 | `proc_assign_rider` | INVALID | rider is NULL | ORA-20005 |  |
| P-I11 | `proc_assign_rider` | INVALID | failed calls changed nothing: order still NEW, no assignment | NEW\|0 |  |
| P-I12 | `proc_assign_rider` | INVALID | order already ASSIGNED cannot be assigned again | ORA-20004 |  |
| P-I13 | `proc_assign_rider` | INVALID | order already DELIVERED cannot be assigned | ORA-20004 |  |
| P-I14 | `proc_complete_delivery` | INVALID | order is NEW, not ASSIGNED | ORA-20004 |  |
| P-I15 | `proc_complete_delivery` | INVALID | order does not exist | ORA-20002 |  |
| P-I16 | `proc_complete_delivery` | INVALID | rating 6 is above the maximum 5 | ORA-20005 |  |
| P-I17 | `proc_complete_delivery` | INVALID | after the failed call the order is still ASSIGNED | ASSIGNED |  |
| P-I18 | `proc_complete_delivery` | INVALID | order is NULL | ORA-20005 |  |
| P-I19 | `proc_complete_delivery` | INVALID | order code has the wrong format | ORA-20005 |  |
| P-I20 | `proc_reassign_order` | INVALID | order does not exist | ORA-20002 |  |
| P-I21 | `proc_reassign_order` | INVALID | order is NEW, not ASSIGNED | ORA-20004 |  |
| P-I22 | `proc_reassign_order` | INVALID | order is already with that rider | ORA-20005 |  |
| P-N6 | `proc_complete_delivery` | NORMAL | last open test order completed with 20 minutes | OK:20 |  |
| K-N1 | `dispatch_pkg.build_workload_snapshot` | NORMAL | all cities: one row per rider is written | (calculated in script) OK: ... |  |
| K-N2 | `dispatch_pkg.build_workload_snapshot` | NORMAL | one city: one row per rider of that city | (calculated in script) OK: ... |  |
| K-N3 | `dispatch_pkg.print_workload_report` | NORMAL | report for one city, top 3 riders | OK |  |
| K-E1 | `dispatch_pkg.build_workload_snapshot` | EDGE | after the one-city run the table still has exactly one row per rider (no doubles) | (calculated from the data in the script) |  |
| K-E2 | `dispatch_pkg.build_workload_snapshot` | EDGE | city code in lower case is accepted | (calculated in script) OK: ... |  |
| K-E3 | `dispatch_pkg.print_workload_report` | EDGE | top 0 prints only the heading and no error | OK |  |
| K-E4 | `dispatch_pkg.print_workload_report` | EDGE | no city and no number: uses the setting REPORT_TOP_N | OK |  |
| K-I1 | `dispatch_pkg.build_workload_snapshot` | INVALID | city does not exist | ORA-20006 |  |
| K-I2 | `dispatch_pkg.build_workload_snapshot` | INVALID | failed call changed nothing in the snapshot table | (calculated from the data in the script) |  |
| K-I3 | `dispatch_pkg.print_workload_report` | INVALID | city does not exist | ORA-20006 |  |
| K-I4 | `dispatch_pkg.print_workload_report` | INVALID | negative number of riders | ORA-20005 |  |
| K-I5 | `dispatch_pkg.format_line (private)` | INVALID | private helper cannot be called from outside the package | ORA-6550 |  |
| T-1 | `SAVEPOINT / ROLLBACK TO` | TRANSACTION | a change after a SAVEPOINT is undone by ROLLBACK TO; the order is NEW again | NEW\|none\|0\|0\|0 |  |
| T-2a | `ROLLBACK` | TRANSACTION | before ROLLBACK the new order is visible in this session (count +1) | (calculated from the data in the script) |  |
| T-2b | `ROLLBACK` | TRANSACTION | after ROLLBACK the new order is gone (count back to the start) | (calculated from the data in the script) |  |
| T-3a | `proc_reassign_order` | TRANSACTION | set-up: order A is ASSIGNED to rider 1; rider 1 has load 1 and rider 2 load 1 | (calculated in script) ASSIGNED\| ... |  |
| T-3b | `proc_reassign_order` | TRANSACTION | reassigning A to the full rider fails with ORA-20001 | ORA-20001 |  |
| T-3c | `proc_reassign_order` | TRANSACTION | after the failure everything is exactly as before (status, rider, assignments, both loads) | (calculated from the data in the script) |  |
| T-3d | `proc_log_denied` | TRANSACTION | the refusal is still in AUDIT_LOG although the reassignment was rolled back | 1 |  |
| T-4a | `proc_reassign_order` | TRANSACTION | rider 2 is free: reassignment succeeds | OK |  |
| T-4b | `proc_reassign_order` | TRANSACTION | order A now ASSIGNED to rider 2, one assignment, rider 1 load 0, rider 2 load 1 | (calculated in script) ASSIGNED\| ... |  |
| T-5a | `proc_assign_rider` | TRANSACTION | invalid vehicle type fails with ORA-20007 | ORA-20007 |  |
| T-5b | `proc_assign_rider` | TRANSACTION | after the failure the order and both riders are unchanged | (calculated from the data in the script) |  |
| T-5c | `proc_complete_delivery` | TRANSACTION | rating 6 fails with ORA-20005 | ORA-20005 |  |
| T-5d | `proc_complete_delivery` | TRANSACTION | after the failure the order is still ASSIGNED and unchanged | (calculated from the data in the script) |  |
| T-5e | `proc_complete_delivery` | TRANSACTION | same order completed correctly afterwards | OK:25 |  |

**Totals:** 87 tests: NORMAL, EDGE, INVALID and TRANSACTION. Run `16_test_cleanup_and_results.sql` for the PASS/FAIL totals.
