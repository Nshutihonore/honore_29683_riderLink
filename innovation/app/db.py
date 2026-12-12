# =====================================================================
# File      : db.py
# Purpose   : Database helpers: connect with the right user, run queries, call the PL/SQL procedures and clean Oracle error messages.
# Student   : NAYIHIKI Nshuti Honore
# Student ID: 29683
# Group     : Wednesday (wed)
# Project   : RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali
# Course    : INSY 8311 Database Development with PL/SQL (AUCA)
# PDB       : wed_29683_honore_riderlink_db
# =====================================================================

import re
import oracledb
import pandas as pd
import streamlit as st

SCHEMA = "honore_admin"   # owner of the tables, views and procedures


def connect(role):
    """role is 'operator' (DISPATCHER_USER) or 'monitor' (BI_USER). Passwords come from .streamlit/secrets.toml, never from the code."""
    o = st.secrets["oracle"]
    u = st.secrets[role]
    dsn = f"{o['host']}:{o['port']}/{o['service']}"
    return oracledb.connect(user=u["user"], password=u["password"], dsn=dsn)


def clean_error(exc):
    """Return (oracle_error_number, readable_message) from a database error. Drops the technical ORA-06512 stack lines."""
    text = str(exc.args[0].message) if exc.args and hasattr(exc.args[0], "message") else str(exc)
    lines = [l.strip() for l in text.splitlines() if l.strip() and not l.strip().startswith("ORA-06512")]
    first = lines[0] if lines else text
    m = re.match(r"ORA-(\d+):\s*(.*)", first)
    if m:
        return int(m.group(1)), m.group(2)
    return 0, first


def query(role, sql, params=None):
    """Run a SELECT and return a pandas table with lower-case column names."""
    with connect(role) as conn:
        cur = conn.cursor()
        cur.execute(sql, params or {})
        cols = [d[0].lower() for d in cur.description]
        return pd.DataFrame(cur.fetchall(), columns=cols)


# ---------- the Phase V procedures, called with named parameters and bind variables ----------
def register_order(restaurant_id, order_type_id, lat, lon, festival="N"):
    with connect("operator") as conn:
        cur = conn.cursor()
        out = cur.var(oracledb.DB_TYPE_VARCHAR, size=30)
        cur.execute(
            f"BEGIN {SCHEMA}.proc_register_order(p_restaurant_id => :r, p_order_type_id => :t, "
            "p_dest_latitude => :la, p_dest_longitude => :lo, p_is_festival => :f, p_order_id => :oid); END;",
            r=restaurant_id, t=order_type_id, la=lat, lo=lon, f=festival, oid=out)
        conn.commit()
        return out.getvalue()


def assign_rider(order_id, rider_id, vehicle_type_id):
    with connect("operator") as conn:
        cur = conn.cursor()
        a = cur.var(int)
        load = cur.var(int)
        cur.execute(
            f"BEGIN {SCHEMA}.proc_assign_rider(p_order_id => :o, p_rider_id => :r, p_vehicle_type_id => :v, "
            "p_assignment_id => :a, p_active_load => :l); END;",
            o=order_id, r=rider_id, v=vehicle_type_id, a=a, l=load)
        conn.commit()
        return a.getvalue(), load.getvalue()


def complete_delivery(order_id, rating=None):
    with connect("operator") as conn:
        cur = conn.cursor()
        minutes = cur.var(int)          # IN OUT: starts empty, the procedure fills it with the minutes taken
        cur.execute(
            f"BEGIN {SCHEMA}.proc_complete_delivery(p_order_id => :o, p_time_taken_min => :m, p_rider_rating => :rt); END;",
            o=order_id, m=minutes, rt=rating)
        conn.commit()
        return minutes.getvalue()


def search_riders(city_code, order_by):
    with connect("operator") as conn:
        cur = conn.cursor()
        ref = cur.var(oracledb.DB_TYPE_CURSOR)
        cur.execute(
            f"BEGIN {SCHEMA}.proc_search_riders(p_city_code => :c, p_order_by => :o, p_rows => :rows); END;",
            c=city_code or None, o=order_by, rows=ref)
        rs = ref.getvalue()
        cols = [d[0].lower() for d in rs.description]
        return pd.DataFrame(rs.fetchall(), columns=cols)
