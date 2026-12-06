# Phase V: PL/SQL development (RiderLink)

- **Student:** NAYIHIKI Nshuti Honore, **ID:** 29683, **Group:** Wednesday (wed)
- **Project:** RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
- **PDB:** `wed_29683_honore_riderlink_db`, user `honore_admin`

All the logic below works on the 11 tables built in Phase IV. The one business rule that drives it: **a rider who is at the capacity of their vehicle cannot be given another open order.**

## What was built

| Type | Object | Parameters | What it does |
|---|---|---|---|
| Function (lookup) | `fn_get_config` | IN key | Returns a business setting from `APP_CONFIG` |
| Function (lookup) | `fn_get_vehicle_capacity` | IN vehicle type | Returns how many open orders that vehicle may carry |
| Function (calculation) | `fn_get_active_load` | IN rider | Counts the rider's open (ASSIGNED) orders |
| Function (validation) | `fn_is_valid_order_code` | IN text | Y/N: is it a possible order code |
| Function (validation) | `fn_rider_can_accept` | IN rider, IN vehicle type | Y/N: is the rider below capacity |
| Procedure | `proc_register_order` | 8 IN, **OUT** order code | Creates a NEW order |
| Procedure | `proc_assign_rider` | IN order, rider, vehicle, condition; **OUT** assignment id, **OUT** load | Assigns a rider, enforces capacity, logs ALLOWED/DENIED |
| Procedure | `proc_complete_delivery` | IN order, **IN OUT** minutes, IN rating | Closes the delivery; calculates the minutes if NULL |
| Procedure | `proc_reassign_order` | IN order, rider, vehicle; **OUT** new assignment | Moves an order to another rider as one unit |
| Procedure | `proc_log_denied` | IN order, rider, reason | Writes a DENIED audit row in an autonomous transaction |
| Package | `dispatch_pkg` | see below | Constants, exceptions, workload snapshot (cursor + bulk), workload report, 2 private helpers |
| Analytics | 4 window-function queries | | `plsql/analytics/` |

Small support objects (`plsql/setup/00_phase5_setup.sql`): table `APP_CONFIG` (settings), table `RIDER_WORKLOAD_SNAPSHOT` (bulk report target), sequence `SEQ_ORDER_ID` (new order codes).

**Package `dispatch_pkg`.** Public: the status constants, the error numbers, the named exceptions, `build_workload_snapshot` and `print_workload_report`. **Private (only in the body):** `check_city_exists` and `format_line`. No user outside the package can call them (test K-I5 proves it).

**Explicit cursor and bulk processing.** `build_workload_snapshot` opens the explicit cursor `cur_rider_load` (with a parameter), fetches with `BULK COLLECT ... LIMIT` and writes with `FORALL ... SAVE EXCEPTIONS`. `print_workload_report` uses the explicit cursor `cur_report` with `OPEN/FETCH/CLOSE`, `%NOTFOUND` and `%ROWCOUNT`.

**Fits the capacity trigger of a later phase.** The rule is already enforced in `proc_assign_rider`; a trigger can later call `fn_rider_can_accept` so that direct inserts cannot bypass it.

## Design questions

### 1. Which business problem does each procedure and function solve, and why should it live in the database?

| Object | Business problem |
|---|---|
| `proc_register_order` | A dispatcher enters a customer order. The database gives it a unique code and the status NEW, so two apps can never invent the same code or a wrong status. |
| `proc_assign_rider` | Riders were assigned by hand and nobody stopped one rider from getting too many orders (the problem statement). The procedure checks the rider's load against the vehicle capacity, assigns, and records the allowed or refused attempt. |
| `proc_complete_delivery` | When food arrives, the order must close, the rider must be free again and the delivery time must be stored. It checks that the time is believable (1 to 180 minutes). |
| `proc_reassign_order` | A rider falls ill or a bike breaks: the order must move to another rider without ever being "nobody's" order. Release and assign succeed or fail together. |
| `proc_log_denied` | A refusal is evidence (who tried to overload whom). It must be kept even when the assignment is rolled back. |
| `fn_get_active_load` | Calculates how busy a rider is right now. Called by `proc_assign_rider`, `fn_rider_can_accept` and usable in reports. |
| `fn_get_vehicle_capacity` | Looks up the capacity of a vehicle type (data, not code). |
| `fn_rider_can_accept` | One yes/no answer for the capacity rule; the APEX dispatch board (Phase I) can call it to grey out full riders, and a later trigger can call it. |
| `fn_is_valid_order_code` | Stops wrong codes before any table is touched, in every procedure. |
| `fn_get_config` | One place to read business settings (see question 3). |
| `dispatch_pkg` | Daily workload snapshot and report for the operations manager. |

**Why in the database and not in the application.** The business rule must hold whoever calls it: the APEX app, a future mobile app, a script or SQL Developer. If the rule were only in the app, a different tool could overload a rider. In the database it is written once, next to the data, runs in the same transaction as the change (so the check and the insert cannot be separated by another user's work: the rider row is locked with `FOR UPDATE NOWAIT` between the check and the insert) and avoids many round trips from the app.

### 2. How will the code keep working if the data type or size of a column changes later?

Every parameter and variable that holds table data is declared with `%TYPE` (for example `delivery_order.order_id%TYPE`, `vehicle_type.max_active_orders%TYPE`) and the package constants for statuses use `delivery_order.status%TYPE`. The cursor row type is `cur_rider_load%ROWTYPE`. So if a column is widened or its type changes, Oracle recompiles the objects and they follow the column; no number such as 12 or 100 is written in the code. `fn_is_valid_order_code` finds the maximum length from the column itself: it assigns the text to a `delivery_order.order_id%TYPE` variable and treats the resulting `VALUE_ERROR` as "too long" (test F-E3 and F-E4 at the 12/13 character boundary). The one place where a length is not taken from a column is the message text of `audit_log.reason`; the messages are short on purpose.

### 3. Which values might change in the future, and how are they kept out of the code?

| Value | Where it lives | Why it may change |
|---|---|---|
| Capacity per vehicle (3, 2, 2, 1) | table `VEHICLE_TYPE` | Management may allow bicycles two orders |
| Late threshold (35 min) | `APP_CONFIG` `LATE_THRESHOLD_MIN` | Service promise changes |
| Longest delivery accepted (180 min) | `APP_CONFIG` `MAX_DELIVERY_MIN` | Data entry limit |
| Orders needed before a rider is ranked (20) | `APP_CONFIG` `MIN_ORDERS_FOR_RANKING` | Fairness rule |
| Rows per fetch in the bulk snapshot (100) | `APP_CONFIG` `SNAPSHOT_BATCH_SIZE` | Tuning |
| Default vehicle condition (2), report size (10) | `APP_CONFIG` | Operational defaults |
| Status words and error numbers | constants in the package spec | One definition, used everywhere |

Changing a setting is one `UPDATE` on `APP_CONFIG`; no object has to be recompiled. The settings are read through `fn_get_config`, and an unknown setting gives a clear error (ORA-20008).

### 4. Which Oracle errors can each subprogram raise, and how are they turned into clear messages?

Application error numbers (all defined once in the package spec):

| Code | Name | Message the user sees (summary) |
|---|---|---|
| ORA-20001 | rider at capacity | "Rider X is at capacity (n of m open orders). Choose another rider." |
| ORA-20002 | order not found | "Order ... does not exist." |
| ORA-20003 | rider not found | "Rider ... does not exist." |
| ORA-20004 | invalid status | "Order ... has status ... Only NEW or CONFIRMED orders can be assigned." |
| ORA-20005 | invalid input | "... is not a valid order code" / "value outside its allowed range" |
| ORA-20006 | city not found | "City ... does not exist." |
| ORA-20007 | vehicle type not found | "Vehicle type ... does not exist." |
| ORA-20008 | setting missing | "The setting ... does not exist in APP_CONFIG." |
| ORA-20009 | referenced row missing | "The restaurant, order type, area, weather or traffic you chose does not exist." |
| ORA-20010 | row busy | "... is being changed by another user. Please try again." |
| ORA-20011 | duplicate | "This rider is already assigned to this order." |
| ORA-20012 | bulk insert failed | "n row(s) could not be written ..." |
| ORA-20099 | unexpected | "Unexpected error in <subprogram>: ..." (original text kept) |

Oracle errors that are translated: ORA-02291 (parent key not found) to 20009, ORA-02290 (check constraint) to 20005, ORA-00001 (unique) to 20011, ORA-00054 (row locked, from `NOWAIT`) to 20010, ORA-01403 `NO_DATA_FOUND` to 20002/20003/20006/20007/20008 depending on what was looked up, ORA-06502 `VALUE_ERROR` to 20005, ORA-24381 (bulk errors) to 20012. Every subprogram ends with `WHEN OTHERS` that either passes our own -20xxx message on unchanged or wraps anything unexpected in ORA-20099 (never a silent failure). Predefined exceptions used: `NO_DATA_FOUND`, `DUP_VAL_ON_INDEX`, `VALUE_ERROR`; named Oracle errors: `e_check_violated`, `e_parent_missing`, `e_resource_busy`, `e_bulk_errors`; user-defined: `e_rider_at_capacity`, `e_order_not_found`. `proc_reassign_order` catches `e_rider_at_capacity` by name to cancel the reassignment.

Per subprogram: `fn_get_config` 20005, 20008 · `fn_get_vehicle_capacity` 20005, 20007 · `fn_get_active_load` 20005, 20003 · `fn_is_valid_order_code` never raises · `fn_rider_can_accept` the errors of the two functions it calls · `proc_register_order` 20005, 20009, 20011, 20099 · `proc_assign_rider` 20001-20005, 20007, 20009-20011, 20099 · `proc_complete_delivery` 20002, 20004, 20005, 20008, 20010, 20099 · `proc_reassign_order` 20001-20005, 20010, 20099 · `build_workload_snapshot` 20006, 20008, 20012, 20099 · `print_workload_report` 20005, 20006, 20008, 20099.

### 5. Where should each COMMIT happen: inside the procedure or in the caller?

**In the caller; none of the business procedures commits.** The caller (APEX page, script) knows what the whole unit of work is. For example a dispatcher screen may register an order and assign a rider and only then save; if each procedure committed, a failure in the second step could not undo the first. `proc_reassign_order` shows the reason: it needs three steps to succeed together, which only works if the procedures it calls do not commit. Each procedure sets a `SAVEPOINT` so that its own work can be undone without touching the caller's earlier work.

**The one exception is `proc_log_denied`**, which has `PRAGMA AUTONOMOUS_TRANSACTION` and commits only its own audit row. The refusal must be kept even though the assignment is rolled back (test T-3d). Because it runs in a separate transaction it can only see committed orders, so the order is saved before the assignment is attempted (the tests commit after registering for the same reason). The test helper `proc_test_record` is autonomous too, so a test rollback cannot erase the test record.

### 6. What does each window-function result tell the business, and what decision follows?

Numbers below are from the Phase IV data (3,236 orders, 100 riders, 11 February to 6 April 2022, from a sample of riders, so the daily volumes show the method rather than the real market). Compare with your own screenshots.

| Query | What the result shows | Decision |
|---|---|---|
| **W1** `RANK` / `DENSE_RANK` / `AVG OVER` (`13_w1`) | For each city the three fastest riders with at least 20 deliveries (51 of the 100 riders qualify) and how many minutes they are above or below the city average. The fastest rider of a city is typically around 24 minutes (for example about 23.6 in Chennai and Pune) against an overall average of 26.2. | Give the best riders the busy shifts or a bonus; coach riders far above their city average. The 20-delivery rule stops a rider with 3 lucky deliveries from ranking first. |
| **W2** `LAG` / `LEAD` (`14_w2`) | For each day the orders, the previous day, the change and the percent change, and the next day. Daily volume in the sample runs from 60 to 86 orders; the biggest one-day fall is 4 March (61 orders, 23 fewer than the day before). | Plan how many riders to put on shift; investigate sharp falls (weather, festival, a rider shortage) before they repeat. |
| **W3** `SUM OVER` / moving `AVG` (`15_w3`) | A running total of orders (reaches 3,236 on the last day) and the average delivery time smoothed over 7 days. The smoothed time rises from about 23.5 minutes in the first week to about 26.4 minutes at the end. | If time rises while volume is steady, add riders or tighten capacity; a flat line means service is stable. |
| **W4** `NTILE` / `RATIO_TO_REPORT` / `ROW_NUMBER` (`16_w4`) | Riders in four workload groups (quartile 1 = busiest) with each rider's share of all deliveries and the late rate (more than 35 minutes). Overall 17.7% of deliveries are late. The busiest quarter averages about 59 deliveries per rider, the lightest about 10. | If the busiest quartile is late more often, move orders away from them; very unequal shares show where capacity is unfair. |

### 7. How do I prove every object compiled without errors?

Every script ends with `SHOW ERRORS`. The script `plsql/setup/99_verify_compilation.sql` recompiles every object in dependency order, then lists `USER_OBJECTS` (every status must be `VALID`), lists `USER_ERRORS` (must return **no rows**) and prints the verdict *ALL PHASE V OBJECTS COMPILED WITHOUT ERRORS*. Screenshot: `screenshots/p5_99_compile.png` (shows the PDB name). It also lists `USER_PROCEDURES` to show that only the public members of the package are visible.

### 8. Naming convention and why it matters

| Item | Convention | Example |
|---|---|---|
| Table / column | lowercase words with underscores | `order_assignment`, `time_taken_min` |
| Function | `fn_` + verb phrase | `fn_get_active_load` |
| Procedure | `proc_` + verb phrase | `proc_assign_rider` |
| Package | `<name>_pkg` | `dispatch_pkg` |
| Parameter | `p_` + name | `p_rider_id` |
| Local variable | `l_` + name | `l_capacity` |
| Constant | `c_` + name | `c_status_assigned`, `c_err_rider_at_capacity` |
| Cursor | `cur_` + name; cursor parameter `cp_` | `cur_rider_load (cp_city)` |
| Record variable | `r_` | `r_line` |
| Collection type | `t_` | `t_load_tab` |
| Exception | `e_` + name | `e_rider_at_capacity` |
| Savepoint | `sp_` + procedure | `sp_assign` |
| Script | number + object name | `09_proc_assign_rider.sql` |

A convention matters because a reader can tell at once whether a name is a parameter, a local variable or a column (a parameter named like a column is a classic bug, because the column wins inside a SQL statement), and because the numbers on the script names show the run order.

## Testing

87 recorded tests (`tests/11` to `tests/16`): normal, edge and invalid inputs for every function and procedure, the package, and the transactions. Each test writes a row to `TEST_RESULT` with the **expected** and the **actual** value and PASS/FAIL; the catalogue is in [tests/test_results.md](../tests/test_results.md).

1. **Normal inputs that must succeed:** tests marked NORMAL (for example P-N2: assign to a free rider, load 1, order ASSIGNED, one ALLOWED audit row).
2. **Edge cases on the boundaries:** capacity exactly full (P-E2), 0, 1, 180 and 181 minutes (P-E6 to P-E11), a 12 and a 13 character order code (F-E3, F-E4), `top 0` in the report (K-E3).
3. **Invalid inputs and the error each raises:** tests marked INVALID, each with its ORA-20xxx code and message; the last query of script 16 lists the messages a user sees.
4. **Recording:** `TEST_RESULT` (expected, actual, message, status). Screenshots of the final query are in `screenshots/p5_*`.
5. **Proof that a failed transaction leaves the data unchanged:** T-3 reassigns an order to a rider who is at capacity. The procedure has already deleted the old assignment and changed the status when the capacity check refuses; it rolls back to its `SAVEPOINT`, and the test compares a one-line description of the data (status, rider, number of assignments and both riders' loads) before and after. They are identical (T-3c). T-5 does the same for a failed assign and a failed completion, and T-2 shows a plain `ROLLBACK` removing an uncommitted order.

**What the tests do not cover:** the lock error ORA-20010 needs two sessions at once, so it is handled in the code (`NOWAIT`) but not tested here.

## Files and run order

See [RUN_ORDER_phase5.md](../RUN_ORDER_phase5.md). Short form: `plsql/setup/00` then the package spec `01`, functions `02` to `06`, procedures `07` to `11`, package body `12`, analytics `13` to `16`, `plsql/setup/99_verify_compilation.sql`, and the tests `tests/11` to `16`.
