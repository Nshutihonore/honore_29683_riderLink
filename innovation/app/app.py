# =====================================================================
# File      : app.py
# Purpose   : RiderLink dispatch app (Streamlit): dashboard, register / assign / complete orders through PL/SQL, rider search, security monitor.
# Student   : NAYIHIKI Nshuti Honore
# Student ID: 29683
# Group     : Wednesday (wed)
# Project   : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
# Course    : INSY 8311 Database Development with PL/SQL (AUCA)
# PDB       : wed_29683_honore_riderlink_db
# =====================================================================

import streamlit as st
import oracledb
import pandas as pd
import db

S = db.SCHEMA
st.set_page_config(page_title="RiderLink", page_icon=None, layout="wide")

# ------------------------------------------------------------------ helpers
@st.cache_data(ttl=60)
def lookups():
    return {
        "restaurants": db.query("operator", f"SELECT restaurant_id FROM {S}.restaurant ORDER BY 1 FETCH FIRST 500 ROWS ONLY"),
        "order_types": db.query("operator", f"SELECT order_type_id, type_name FROM {S}.order_type ORDER BY 1"),
        "riders": db.query("operator", f"SELECT rider_id, rider_code, city_code FROM {S}.rider ORDER BY rider_code"),
        "vehicles": db.query("operator", f"SELECT vehicle_type_id, type_name, max_active_orders FROM {S}.vehicle_type ORDER BY 1"),
        "cities": db.query("operator", f"SELECT city_code FROM {S}.service_city ORDER BY 1"),
    }


def run_action(label, fn, *args, **kw):
    """Run a PL/SQL call. A refusal from the database (rule, privilege, bad input) is shown as the user-friendly message."""
    try:
        return True, fn(*args, **kw)
    except oracledb.DatabaseError as exc:
        code, msg = db.clean_error(exc)
        st.error(f"{label} refused by the database (ORA-{code}): {msg}")
        if code in (20101, 20102):
            st.info("The database rule stopped this change, and the denied attempt was written to the audit log. "
                    "Open the Security monitor page to see it.")
        return False, None


def rule_banner():
    try:
        df = db.query("operator", f"SELECT {S}.fn_check_restriction AS rule_status, "
                                  "TO_CHAR(SYSDATE, 'Dy DD-Mon-YYYY HH24:MI', 'NLS_DATE_LANGUAGE=ENGLISH') AS now FROM dual")
        status, now = df.iloc[0]["rule_status"], df.iloc[0]["now"]
    except Exception as exc:
        st.warning(f"Could not read the rule status: {exc}")
        return
    if status == "WEEKDAY":
        st.warning(f"Database clock: {now}. It is a weekday, so register, assign and complete are blocked by the Phase VI rule. "
                   "Try one to see the denial.")
    elif status == "HOLIDAY":
        st.warning(f"Database clock: {now}. Today is a public holiday, so changes are blocked by the Phase VI rule.")
    else:
        st.success(f"Database clock: {now}. Today is a free weekend day, so changes are allowed.")


# ------------------------------------------------------------------ pages
def page_dashboard():
    st.header("Dashboard")
    st.caption("Read-only data from the reporting views (login: BI_USER).")
    k = db.query("monitor", f"""SELECT COUNT(DISTINCT order_id) AS total,
                                       COUNT(DISTINCT CASE WHEN status = 'DELIVERED' THEN order_id END) AS delivered,
                                       ROUND(AVG(time_taken_min), 1) AS avg_min,
                                       COUNT(DISTINCT rider_code) AS riders
                                  FROM {S}.vw_order_details""").iloc[0]
    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Orders", int(k["total"]))
    c2.metric("Delivered", int(k["delivered"]))
    c3.metric("Average delivery (min)", k["avg_min"])
    c4.metric("Riders working", int(k["riders"]))

    left, right = st.columns(2)
    with left:
        st.subheader("Orders per day")
        d = db.query("monitor", f"SELECT order_date, orders FROM {S}.vw_daily_summary ORDER BY order_date")
        st.line_chart(d.set_index("order_date")["orders"])
    with right:
        st.subheader("Deliveries per city")
        c = db.query("monitor", f"SELECT city_name, deliveries, riders FROM {S}.vw_city_workload ORDER BY deliveries DESC")
        st.bar_chart(c.set_index("city_name")[["deliveries", "riders"]])

    st.subheader("Top 10 riders by deliveries")
    r = db.query("monitor", f"""SELECT rider_code, city_code, deliveries, avg_minutes, avg_rating
                                  FROM {S}.vw_rider_performance ORDER BY deliveries DESC FETCH FIRST 10 ROWS ONLY""")
    st.dataframe(r, hide_index=True)


def page_register():
    st.header("Register a new order")
    rule_banner()
    L = lookups()
    with st.form("register"):
        rest = st.selectbox("Restaurant", L["restaurants"]["restaurant_id"].tolist())
        ot = L["order_types"]
        otype = st.selectbox("Order type", ot["order_type_id"].tolist(),
                             format_func=lambda i: ot.loc[ot["order_type_id"] == i, "type_name"].iloc[0])
        c1, c2 = st.columns(2)
        lat = c1.number_input("Delivery latitude", value=-1.9500, format="%.6f", min_value=-90.0, max_value=90.0)
        lon = c2.number_input("Delivery longitude", value=30.0600, format="%.6f", min_value=-180.0, max_value=180.0)
        fest = st.checkbox("Festival day")
        go = st.form_submit_button("Register order")
    if go:
        ok, oid = run_action("Register order", db.register_order, int(rest), int(otype), float(lat), float(lon), "Y" if fest else "N")
        if ok:
            st.success(f"Order registered. The new order code is {oid}.")
            st.cache_data.clear()


def page_assign():
    st.header("Assign a rider to an order")
    rule_banner()
    L = lookups()
    new = db.query("operator", f"SELECT order_id FROM {S}.delivery_order WHERE status IN ('NEW','CONFIRMED') "
                               "ORDER BY time_ordered DESC FETCH FIRST 50 ROWS ONLY")
    with st.form("assign"):
        oid = st.text_input("Order code (0x...)", value=new["order_id"].iloc[0] if len(new) else "")
        rd = L["riders"]
        rider = st.selectbox("Rider", rd["rider_id"].tolist(),
                             format_func=lambda i: f"{rd.loc[rd['rider_id'] == i, 'rider_code'].iloc[0]} ({rd.loc[rd['rider_id'] == i, 'city_code'].iloc[0]})")
        vt = L["vehicles"]
        veh = st.selectbox("Vehicle", vt["vehicle_type_id"].tolist(),
                           format_func=lambda i: f"{vt.loc[vt['vehicle_type_id'] == i, 'type_name'].iloc[0]} (max {vt.loc[vt['vehicle_type_id'] == i, 'max_active_orders'].iloc[0]} active)")
        go = st.form_submit_button("Assign rider")
    if new is not None and len(new):
        st.caption("Latest orders waiting for a rider: " + ", ".join(new["order_id"].head(8)))
    if go:
        ok, res = run_action("Assign rider", db.assign_rider, oid.strip(), int(rider), int(veh))
        if ok:
            st.success(f"Assigned. Assignment {int(res[0])}; the rider now has {int(res[1])} active order(s).")


def page_complete():
    st.header("Complete a delivery")
    rule_banner()
    ready = db.query("operator", f"SELECT order_id FROM {S}.delivery_order WHERE status = 'ASSIGNED' "
                                 "ORDER BY time_ordered DESC FETCH FIRST 50 ROWS ONLY")
    with st.form("complete"):
        oid = st.text_input("Order code (must be ASSIGNED)", value=ready["order_id"].iloc[0] if len(ready) else "")
        rate = st.slider("Rider rating", 1.0, 5.0, 4.5, 0.1)
        go = st.form_submit_button("Mark as delivered")
    if go:
        ok, mins = run_action("Complete delivery", db.complete_delivery, oid.strip(), float(rate))
        if ok:
            st.success(f"Delivered in {mins} minutes.")


def page_search():
    st.header("Search riders (injection-safe)")
    L = lookups()
    st.caption("Calls proc_search_riders. The city must be letters only and the sort column must be on the whitelist; "
               "values travel as bind variables.")
    c1, c2 = st.columns(2)
    city = c1.text_input("City code (leave empty for all)", value="")
    sort = c2.text_input("Sort by (RIDER_CODE, RIDER_ID or CITY_CODE)", value="RIDER_CODE")
    st.caption("Try an attack: city  X' OR '1'='1   or sort  rider_id,(SELECT 1/0 FROM dual). The database refuses both.")
    if st.button("Search"):
        ok, df = run_action("Search", db.search_riders, city.strip(), sort.strip())
        if ok:
            st.dataframe(df, hide_index=True)
            st.caption(f"{len(df)} rider(s) found.")


def page_monitor():
    st.header("Security monitor")
    st.caption("Reads the audit log through a read-only view (login: BI_USER). Press the button to see new attempts.")
    st.button("Refresh now")
    a = db.query("monitor", f"""SELECT COUNT(*) AS attempts,
                                       NVL(SUM(CASE WHEN result = 'DENIED' THEN 1 ELSE 0 END), 0) AS denied,
                                       COUNT(DISTINCT db_user) AS users
                                  FROM {S}.vw_bi_audit_events""").iloc[0]
    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Attempts logged", int(a["attempts"]))
    c2.metric("Denied", int(a["denied"]))
    c3.metric("Denied share", f"{(100 * a['denied'] / a['attempts']) if a['attempts'] else 0:.1f}%")
    c4.metric("Users seen", int(a["users"]))

    left, right = st.columns(2)
    with left:
        st.subheader("Denied attempts per day and user")
        d = db.query("monitor", f"""SELECT event_date, db_user, COUNT(*) AS denied FROM {S}.vw_bi_audit_events
                                     WHERE result = 'DENIED' GROUP BY event_date, db_user ORDER BY event_date""")
        if len(d):
            st.bar_chart(d.pivot(index="event_date", columns="db_user", values="denied").fillna(0))
        else:
            st.write("No denied attempts yet.")
    with right:
        st.subheader("Denied by reason")
        r = db.query("monitor", f"""SELECT reason, COUNT(*) AS denied FROM {S}.vw_bi_audit_events
                                     WHERE result = 'DENIED' GROUP BY reason ORDER BY denied DESC""")
        if len(r):
            st.bar_chart(r.set_index("reason")["denied"])

    st.subheader("Latest attempts (newest first)")
    t = db.query("monitor", f"""SELECT logged_at, db_user, table_name, operation, result, reason, rows_affected, message
                                  FROM {S}.vw_bi_audit_events ORDER BY log_id DESC FETCH FIRST 50 ROWS ONLY""")
    st.dataframe(t, hide_index=True)

    st.subheader("Upcoming public holidays (changes are blocked on these days)")
    h = db.query("monitor", f"SELECT holiday_date, weekday, holiday_name FROM {S}.vw_upcoming_holidays ORDER BY holiday_date")
    st.dataframe(h, hide_index=True) if len(h) else st.write("None in the next month.")


# ------------------------------------------------------------------ navigation
st.sidebar.title("RiderLink")
st.sidebar.caption("Order tracking and rider assignment, Kigali")
PAGES = {
    "Dashboard": page_dashboard,
    "Register order": page_register,
    "Assign rider": page_assign,
    "Complete delivery": page_complete,
    "Search riders": page_search,
    "Security monitor": page_monitor,
}
choice = st.sidebar.radio("Page", list(PAGES))
try:
    PAGES[choice]()
except oracledb.DatabaseError as exc:
    code, msg = db.clean_error(exc)
    st.error(f"Could not read from the database (ORA-{code}): {msg}")
    st.info("Check that the database is running, the secrets.toml values are right and the users exist (scripts 31 and 40).")
except KeyError:
    st.error("Missing .streamlit/secrets.toml. Copy secrets.toml.example to secrets.toml and fill in the passwords.")
