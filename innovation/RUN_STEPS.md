# Run steps: RiderLink Dispatch Console

## A. Database side (once, SQL Developer, connected as `honore_admin` to `wed_29683_honore_riderlink_db`)
1. Make sure Phase VI scripts are installed (users `dispatcher_user`, `reader_user` exist; script `31_security_roles_users.sql`).
2. Open `innovation/sql/40_bi_user_and_views.sql`, press **F5**, type a password for `bi_user` when asked.
3. Connect as `bi_user` (same host/port/service) and run `tests/28_test_bi_user.sql`: all B-1..B-8 must PASS. Screenshot it.

## B. Option 1: run inside the Windows VM (simplest)
1. Install Python 3.10+ from python.org. Tick **Add python.exe to PATH**.
2. Open Command Prompt in the folder `innovation\app`:
   ```
   python -m venv venv
   venv\Scripts\activate
   pip install -r requirements.txt
   ```
3. Copy `.streamlit\secrets.toml.example` to `.streamlit\secrets.toml`. Set `host = "localhost"` (or the VM IP) and put your two real passwords in place of `<your_password>`.
4. Start: `streamlit run app.py`. If it asks for an email, just press Enter. The browser opens http://localhost:8501.

## C. Option 2: run on the Mac
1. In Terminal: `python3 -m venv venv && source venv/bin/activate && pip install -r requirements.txt`
2. Check the VM is reachable: `nc -vz 192.168.245.128 1521` (must say succeeded). If not, allow port 1521 in the Windows firewall.
3. Fill `.streamlit/secrets.toml` with `host = "192.168.245.128"` and run `streamlit run app.py`.

## D. Troubleshooting
| Message | Meaning |
|---|---|
| ORA-01017 | wrong password in secrets.toml |
| ORA-12514 / DPY-6001 | wrong service name; use the PDB name, not XE |
| DPY-6005 / timeout | host or port unreachable (firewall or wrong IP) |
| ORA-00942 on a page | script 40 or Phase IV/V objects not installed |
| ORA-20101 / 20102 | **not an error in the app**: the business rule refused the action (weekday / holiday) |

## E. Before pushing to GitHub
`git status` must NOT list `secrets.toml`. Only `secrets.toml.example` (with `<your_password>`) is committed.
