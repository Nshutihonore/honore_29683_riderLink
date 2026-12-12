# Innovation: RiderLink Dispatch Console (Python + Streamlit)

**Student:** NAYIHIKI Nshuti Honore, ID 29683 | **Group:** Wednesday (wed)
**Project:** RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
**PDB:** `wed_29683_honore_riderlink_db` | **Schema owner:** `honore_admin`

## What it does
A small web application that sits on top of the real Oracle database. It has six pages:

| Page | Database login | What happens |
|---|---|---|
| Dashboard | `bi_user` (read-only) | KPIs, orders per day, workload per city, top riders (views only) |
| Register order | `dispatcher_user` | calls `proc_register_order` |
| Assign rider | `dispatcher_user` | calls `proc_assign_rider` |
| Complete delivery | `dispatcher_user` | calls `proc_complete_delivery` |
| Search riders | `dispatcher_user` | calls `proc_search_riders` (bind variables, injection-safe) |
| Security monitor | `bi_user` (read-only) | live view of `dml_audit_log` through `vw_bi_audit_events`, upcoming holidays |

**The app contains no business rules.** Every rule (no INSERT/UPDATE/DELETE on weekdays or holidays, vehicle load limits, status flow) stays in PL/SQL and in the Phase VI triggers. If someone registers an order from the web page on a weekday, the trigger raises `ORA-20101`, the app only shows that message, and the denied attempt is written to `dml_audit_log`, where the Security monitor page shows it a moment later.

## Why Streamlit and not Oracle APEX
The Phase 0 plan named Oracle APEX. Oracle Database 21c XE does not include APEX; it needs a separate download and an ORDS web server. I work on a MacBook with Oracle running inside a Windows virtual machine, so I chose a Python app instead. It connects to the same PDB with `python-oracledb` in *thin mode* (no Oracle Client needed), runs on both Windows and macOS, and keeps the same architecture: web page -> PL/SQL procedures -> triggers.

## Tools and versions
- Oracle Database 21c Express Edition, PDB `wed_29683_honore_riderlink_db`
- Python 3.10 or newer
- Streamlit >= 1.36, python-oracledb >= 2.0 (thin mode), pandas >= 2.0 (see `app/requirements.txt`)

## How to connect to the PDB
The app reads host, port and service name from `app/.streamlit/secrets.toml`, which is **never committed** (see `.gitignore`). Copy `app/.streamlit/secrets.toml.example` to `secrets.toml` and fill in your own values:

```toml
[oracle]
host = "192.168.245.128"          # IP of the Windows VM running Oracle
port = 1521
service = "wed_29683_honore_riderlink_db"

[operator]                         # PL/SQL procedure calls
user = "dispatcher_user"
password = "<your_password>"

[monitor]                          # read-only dashboards
user = "bi_user"
password = "<your_password>"
```

## Security design
- Two least-privilege logins. `dispatcher_user` has only EXECUTE on the procedures (no table DML). `bi_user` has only SELECT on five views, no tables, no procedures (proved by `tests/28_test_bi_user.sql`).
- All SQL uses bind variables; the search page passes user text to `proc_search_riders` which uses a CASE whitelist and `DBMS_ASSERT`.
- Passwords live only in `secrets.toml` (git-ignored) and in `ACCEPT ... HIDE` prompts in the SQL scripts.
- The app cannot bypass the rules: it has no way to write to a table except through the procedures, and the triggers fire inside them.

## How to run
See [`RUN_STEPS.md`](RUN_STEPS.md). Short version:
1. As `honore_admin` run `sql/40_bi_user_and_views.sql` (creates `bi_user`, one view, one role).
2. `cd app`, create a virtual environment, `pip install -r requirements.txt`.
3. Create `.streamlit/secrets.toml` from the example.
4. `streamlit run app.py` and open http://localhost:8501.

## Live demo flow
1. Open **Security monitor**: note the current number of DENIED attempts.
2. Open **Register order** and press the button on a weekday. The red message from the database appears (`ORA-20101 ... not allowed on weekdays`).
3. Go back to **Security monitor**, press Refresh: a new DENIED row for `DISPATCHER_USER` appears.
4. Open **Search riders** and type `' OR 1=1 --`: it returns no rows (injection fails).
5. On a weekend (or with the test clock in a SQL Developer session) show an ALLOWED order and the **Dashboard** changing.

## Screenshots (folder `screenshots/`)
- `01_login_pdb.png` SQL Developer connected to the PDB (shows the PDB name)
- `02_dashboard.png`
- `03_register_denied.png` weekday refusal
- `04_security_monitor.png` new DENIED row
- `05_search_injection.png`
- `06_bi_user_tests.png` result of `tests/28_test_bi_user.sql`

## Files
- `app/app.py` pages and layout
- `app/db.py` connection and procedure calls (bind variables only)
- `app/requirements.txt`
- `app/.streamlit/secrets.toml.example` placeholders only
- `sql/40_bi_user_and_views.sql` view, role, user
- `.gitignore` keeps `secrets.toml`, `venv/` out of GitHub
