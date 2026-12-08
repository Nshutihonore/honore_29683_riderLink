# trace/: SQL Trace and TKPROF output (Phase VI)

| File | What it is |
|---|---|
| `tx1_bulk_tkprof.txt` | TKPROF report of transaction 1: ONE `INSERT ... SELECT` that creates 200 orders |
| `tx2_rowbyrow_tkprof.txt` | TKPROF report of transaction 2: a loop of 200 `proc_register_order` calls |
| `trace_comparison.md` | The two reports side by side (parse, execute, fetch counts and times) and the conclusions |

How they were made (see `RUN_ORDER_phase6.md`): scripts `tests/25_trace_tx1_bulk.sql` and `tests/26_trace_tx2_rowbyrow.sql` switch SQL Trace on with `DBMS_SESSION.SESSION_TRACE_ENABLE`, run the transaction, switch it off and print the trace file path. The raw `.trc` files were then formatted with:

```
tkprof <trace file>.trc tx1_bulk_tkprof.txt sys=no sort=prsela,exeela,fchela waits=yes
```
