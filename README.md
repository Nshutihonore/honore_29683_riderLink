# RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali

| | |
|---|---|
| **Student** | NAYIHIKI Nshuti Honore |
| **Student ID** | 29683 |
| **Group** | Wednesday (wed) |
| **Course** | INSY 8311: Database Development with PL/SQL |
| **Instructor** | Eric Maniraguha |
| **University** | Adventist University of Central Africa (AUCA) |
| **Pluggable database (PDB)** | `wed_29683_honore_riderlink_db` |
| **Database user** | `honore_admin` (owner of the schema) |
| **Tools** | Oracle Database 21c XE, Oracle SQL Developer, Python 3 + Streamlit (innovation), draw.io |
| **Repository** | `honore_29683_riderLink` |
| **Status** | Phase VII: final integration (Phases 0 to VI complete) |

**Quick links:** [Business process](#3-business-process) | [ERD and data dictionary](#4-database-design) | [How to run](#6-how-to-run-everything-step-by-step) | [PL/SQL, triggers, security](#7-plsql-triggers-and-security-summary) | [Innovation](#8-innovation-live-web-app-on-the-oracle-database) | [Data pipeline](#9-data-pipeline) | [References](#12-references)

---

## 1. Problem statement

Online food delivery in Kigali runs on motorbike riders. When orders arrive faster than a dispatcher can track them, riders are assigned by hand, often through chat groups or memory, and nothing in the system stops one rider from being given more active orders than they can safely carry. Overloaded riders deliver late, ride under time pressure and carry unstable loads, which hurts customers, restaurants and the riders themselves.

This project builds an Oracle database that records restaurants, orders and riders, and enforces the rule **"a rider who is already at capacity cannot be assigned another order"** inside the database itself, so the rule holds no matter which tool a dispatcher uses. A second rule, added in Phase VI, refuses any change to the order data on weekdays and public holidays and records every attempt in an audit log.

## 2. Objectives

**Main objective:** design and build an Oracle database with PL/SQL that records food-delivery orders and rider assignments and prevents over-capacity assignments.

**Specific objectives**
1. Model the order-to-delivery business process and normalize real delivery data to Third Normal Form (3NF).
2. Build PL/SQL procedures, functions, cursors, window-function queries and a package to register orders, assign riders, complete deliveries and report rider workload.
3. Enforce the capacity rule and the weekday/holiday restriction with triggers, and record every attempted and denied action in an audit log.
4. Secure the database with least-privilege roles, bind variables and injection-safe search.
5. Provide a live web application on the real database that calls the PL/SQL procedures and shows the audit log, without moving any business rule out of PL/SQL.

## 3. Business process

**Process modelled:** order-to-delivery with capacity-controlled rider assignment. A customer places an order, the dispatcher enters it, the restaurant accepts or rejects it, the dispatcher assigns a rider, and the database checks the rider's load. If the rider is at capacity, a trigger blocks the assignment and logs the attempt; otherwise the rider collects and delivers the food and the order is closed. Actors: customer, dispatcher, restaurant, rider, operations manager, the dispatch application and the Oracle database.

- **Modelling tool:** draw.io (diagrams.net), BPMN-style swimlane diagram.
- **Published diagram:** [Open the RiderLink business process diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&title=RiderLink_business_process.drawio&dark=auto#R%3Cmxfile%3E%3Cdiagram%20id%3D%22riderlink-phase1%22%20name%3D%22Order-to-Delivery%20with%20Rider%20Assignment%22%3E7Z1bd5s6FoB%2FjVdzHtqFxP3R8SXNTJJmbJ9z2qcuxSgxEwwewE1yfv1IXGwQOMGyRIjrPjRYXIz3t%2FeWtCVt9dTB8vkiRKvFdeBgrwcV57mnDnsQAhvY5A8teclKoK2kJQ%2Bh62Rl24Kp%2Bw%2FOCvPL1q6Do9KFcRB4sbsqF84D38fzuFSGwjB4Kl92H3jlb12hB1wpmM6RVy3923XiRf7DoLI98RW7D4v8q4GanVmi%2FOqsIFogJ3gqFKmjnjoIgyBOj5bPA%2BxR8eWCSe8b7zi7ebMQ%2B3GTG2I3Jr%2BqclP2nCh%2ByX9zjJ%2FJufNFvPRIASCHyHMffHLs4Xt65hcOY5fIqJ8VL13HoTefPy3cGE9XaE6f9ERUgpTdB36ccSUvmH3OvgxknweBF4TJl6sAQkPtk%2FL0tX4hb5291oRoQnjl%2Bo89ch4q5%2BvI9XEUkcPbMJinR5kGDsjht5Bc%2FjkOPg%2Bx55I3fiFlTy5hApUBIq%2Foxi%2BfB%2BS7w8DzsENKk%2BeTv%2F0oIj9rSQUElbPz2%2BsbKp4nd%2BkhH1NddtFDiJZ%2FZC9IZIGfC6LMhH%2BBgyWOk29dFPRDh%2BltTwVlgnqmIdljcoXJbMbKtDnT5IfNg7esyUGGux49WscLIuCD2Ifpj%2BCGD7QqbE3X%2B4ZWB%2Fum%2F%2BPy6%2BW%2FL0npTbRYxy45%2BBr4QUgJ9Aawd26Sg0tyqQJtw1JLpTfTH%2BSPpQJQLL5doIjefVksnBFnkuqTE6KnL24giqpulqECVRWOlSqk0oRqGKx9B9O7lB2gCsDvXc8rMBprY3N8TsojYiqPuHDGVvpaf7Q5k%2FtH8EWvI8ol2I03LdqLZb1qL7ngD5Wsh%2B6wJ128g%2FHQGg72Fm%2BdF80NTX3FqxI34P5DziEve9sKp8E6ionAQmG8XvduomjVVIdiQY36YzC23ssO9P3tACoiDUG6fDtnCEM3WqF4vkgaBWffQjSnzSelfzv6ToW6WvG1AOpQvm4iwkDCo64rIIeNqLpIG5Eu387ZyMYqhihGd2n76uz2ikhs%2Bp8rPvuow%2Fi6fQiDqJ7qEEa0htA6RLp8O2cfExzFaB0i2pdspa4QBkw76roCaBz9CqF1hXT5ds8W0viKIFpv9CpEsdKPu0qA%2B5uBZYs0A%2Bny7ZwZfFvhEMVu4CfxSuSjB16rqIH3RiRRBLq8p42dSuS8yjBYh%2FPsqmkFK31CLmM%2F8GkMsUy6QJVlVGsxhAFU6RnsO30a%2FCfFd14wf0yLxq6XPw4%2Fu%2FH35EEK%2BZcV%2FKBf%2B0XfFgyfsxdJPrzkH3wise%2FJtfnNtKR8Ny3Z3p58eilpRIzCB5xJa7aDdkhsJHZ%2FlcV8EDvIx25WtckOwCux%2BsHSfBOeXoGncMGDbcFTOeHBE7yd8NS24Gmc8NQuwjvQbYqCpx0IL7mV%2FGL0UrhgFbh%2BHBWefEsLtnWqZpUrVa087EoO0idu1WLzas00RefUFO0INUVQBXvRWgVr8MG7%2BBgVrHKQjwacZq63Bc%2FktDz9BG8XvFFrlmcdk%2BV1w23OzLbg2ZyWZ3YRXjcsb2a0BS%2Bfq7c3PeNEbyc9qzV6nPGcmdVFeh1xnHZr9HgjOnYX6XUkKACU1vDxxnRyn9stft2wvovWInKAM6pz0cmQXDfozUBrXQbAG2oBnew0dKTlAlqLqQLOaMsMdDKqqhxif%2BADtl044y3d9J5dabu0V%2FlxRlxm4Bj5mdBUBfCbHFr5cY1pAGAw82cMZi0Ze4PCTrgxBI%2BCgO6EhBwULZJrQfbhFsUxDuniJ1IBKVqd%2FumaMTL7Zf0LVtgvqZ8iTv0g0b8Pq34Wq0zZ4qhd2mez2lq%2B%2FnDlg5wRrUkn24XdaNdPWquY8ofsTU98vfQ%2BruNd2v2D9vhyxrwk8D0a65yBQ0dZ%2BRoem%2Fnq%2BRRFdhH7WzdAUxfs%2B7lDch9jGPiduiWtjUZB3plW4GMMR70Lv%2Bv2ZqhyxuSuT02vnfRGrUXkIGdEbnCqmnfTa6thNd2NqoDF89xVRGm8tQ6jsGIC9navmGDXa1gjY2DX8huZQxVWaMNkvUaeleSKLiq5DSKXrrCggIM4Dpa9atqSOFj1alZnbLMfKE8oaboocUD%2BC0LexUtqZhKFVRp5Uf6QvEGbNWlAHhg9BObsFcOrW1kD3iaKwnkJKLOeL%2FlXB041NVMbV8HtoSQRTdjjP1wl%2BYeG2rZkkgm6NonMrUd%2FSg4vyfIyXwRBsko5LKzMpOmCyC9fUtrId%2Bj%2FjhMmGYU4gJuwAhyosEQcalqJuG0LAA5PwEd%2BnJhuZq0KcQGbhA1J2efE2fayvF8t0YWqCLx7Lp4%2BRrwhfnAjQvhnwaDJaddBMd6YrutHhGhBCc5uRn%2FzpSLgYK1amgDWey4OPkbWEzzHtHGz5ejgGLne1kc7eO460oxYA2WwhggjvmhWKS%2BC5d06atDEqlBUB7UhxbHdt6C%2Bo%2BlUx7FJgr6dTS7s0bZ10xbXtwwvms%2FxKqb6POZialRXwxrl1bAGmytB0wXY6p4rmI%2FRVqe46G9JuypeUzOdjP41GsxGQ1kmqltlE9UVAb531MhEZfeCxuPBcAjrIJ%2BbYAAGFcjUkD3GENmMjayhbjI3Nk3vWdYOo74F5qT1cq4NIf4vnlOzltN3MnKd2KzGgwJs2jzZdD9xxwWQaaVLjDtpXK1CTKRDHtKjSXUDPrwNbNzUJVTD%2BcKD35nvDp89%2BHYzvpxcy3PaLFAhTjtfi%2FA7A%2F3LxU9UBNh3UrNM2G6by2GW3vgpCB%2B9ANGiMydLcUiO7wIUOtK6SSx1MV1i%2B0R9ij2a9pwIsoA4BT733PljL89nTXGj5Ohncpk01DaUgTpf7%2FA7s55gtDHkT1ECb%2BGm6RfnWUbzDXw0j9Pec2rq7aAWEvzIZ%2FcedR857QuzDe3NYEUF%2FVXqsNOudQG3tL7ydh%2BDnK2I3FGbhRO%2FsxnPSL8syfmlJKOPSQ293XKA3kCMllbgDvbdZGcCOmdsueJLIdnAjAE0ZAQxwSliTapn6oM%2F5RXz%2FdrzPpG%2FSxxFycYjFPYqraaRH8RprumQO1EiD2xB9XMzr33UsCd4TtrcNeYclfpa%2Fen08uKG9LAKpo484tg5gyRNoCu2hF7X5OTMC8MUqLhtTNYCp1vLJK1zmSESthVmivDek5M9w2zjoA2%2BdCbIfDtDJOtY41WQxMSczUZDkqxYUyWQHpxIF6xYpqFW%2BImY9jFqhO80XtF0vCIzYmkDFsAwYEkJBM32Og1DwmsUPpbcMKmAlysPJ5NDzvLjn%2Fl5aREwYKhSmtinUQs48NLZe6%2B3sIejq8u%2FRhN5gxgVwkLa09en9jSpiX%2Bl4xiFYYpNAyuf90PDIp9L7e2kF9USaxsIYD1qFBzpZLUtaqr1puoNE%2BbyalyLmSNg558PAXj3cwZ%2FyhyUUJUqL6Ab%2BkCp48WYcnUzg7prX9vkANRaJxeiPFFEAREs25iqlwkRRkIIqSdCkgiRCkIQIZmVXh0hZhlJ64QGsgjlO8oKJqSdbEgQIR2WbcgQ5OX01gmNDB0o70joT0mEDLtMSLPF2JBxIiSIkGXIIWSdvJwkQqLackA5IRKECChMj0hUWwGA1hkda3MOqKYkRu13W4%2BWEVTk1EaEUdvdomNtMABgWnIYnRp1whiZmhQ7um6%2FOjraJgOLyBYx4uH9bLbPNPktMUOh4RBwHUxWiIzwNV3vGxojfFgn7MrKZA7R53IuiJ7Zf1ezyg5MBwKWrRLJNxpO7KjkbwJRwlaZNcJ6WdiGYggRdqMFSh0V9g8sTLVZaTPxFkNXhUgbfGSvIk23SXOV2bpSETCnn4r7I7uSTUYgEROwayAAZk9uoDBKD%2FOhlUMpNFq13FEK8nwM6QAwWm8IcjIf2aeXZk8Ibr8AhSVgMJWqKsjvNFoA2lEC2ZziECOHb8ZwjeTNsuAtxtOYiiVE7q8ldfwocj9snmeN7G1G6XWFUXpNjNLnX%2F0hhV%2BYm5nO6mpP%2FqYiptsEP3LbcoVDN3DceS%2BfdSVL%2BmZF%2BiK0Hz9g37kLnpsQKCeL3XuV8I6JkbbS1%2FqjHVGciri5pJuLslijWkxMgMlkBRQhNWoi3tiNPSxXxYvqrO6IctXNXqzI9yp5Y1E6zMiYGSMjMhYR8YqaiHY773O3jnImyhWjo7AmYGiVpKexGmqK0NAobk8zax3oNMt%2FhH8lTWcxomOcp2nIEF0jm26ieFyThttSO2BL0Tv83no3Sqa%2By9Q6CKWoXSPBlQdg5K5fkKaJennauSrHA8bvrYl9mlkmSTUjRmxMn1VTNBlie2ikhpukMsITyIjRurxJUox2wbL4Kv7PENHnf3hvrRviuRvRdSZytE5XpRjrfSajRtthvLr1hbzNLurFt9%2B2T5VtmthUu0Bhl6qnu39kt21FWn2S9daT0r0yKk%2Fq7b%2F3E%2BH13no%2Bxf9bYz%2FZteA%2ByfUkRt3ZkKzBjCmL0nfYkr5L3VdPikVYQJRFWGabFgHf2yIu%2FfsgXKJkkaFgowBlo7BMKUZxxzEHSeTUyu5Po2Q3EyaCFzFEdxc3krxE3R2EONmagkdftaq%2BMo0WoGhyFJZj7qnICXLdnwwH813qRCus5IG1NxV2Qt7Zxb%2FkqSzMZ%2FgIVlkoUWUbTLvt%2FhRbrdrDEaOyjSQvUWX%2FXDkyfaymy%2FGxHMkxGyssE4eVqrBDWQprqJJ8bCPJSw1lZCmJ6EuTXxPOF65Ej2sYUjyuH8SSRwmlDoQPUUwzpt8h0vWkGXiXae4olAY33aQsXiDa7YqDdZIhP15QaMTZoDsU4S%2FkmDxIOXNqcf5BZUUfQuRE%2Fl9HSSLfBQ5xnvOE5gpNcv%2BG9ObHdLMN0tXZfBNaO27y%2FSFyvS98%2BlEzlGwwoYDKMKe9%2F4xn8jEMyA8tdDMJr8V1QIRDCv8P%3C%2Fdiagram%3E%3C%2Fmxfile%3E)
- [Diagram and supporting tables (PDF)](docs/business_process/business_process_diagram.pdf) | [One-page explanation (PDF)](docs/business_process/business_process_explanation.pdf) | [Editable diagram (.drawio)](docs/business_process/RiderLink_business_process.drawio)

## 4. Database design

![RiderLink ERD](docs/design/erd.png)

- **Dataset card (source, licence, size, quality counts):** [data/dataset_card.md](data/dataset_card.md)
- **Normalization UNF to 3NF with real rows:** [docs/design/normalization.md](docs/design/normalization.md)
- **Data dictionary (tables, columns, constraints, indexes, views):** [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
- **11 tables:** `SERVICE_CITY`, `RIDER`, `VEHICLE_TYPE` (holds `max_active_orders`), `RESTAURANT`, `AREA_TYPE`, `WEATHER_CONDITION`, `TRAFFIC_LEVEL`, `ORDER_TYPE`, `DELIVERY_ORDER`, `ORDER_ASSIGNMENT`, `AUDIT_LOG`; Phase VI adds `HOLIDAYS` and `DML_AUDIT_LOG`.
- **Foreign-key actions:** 1 `ON DELETE CASCADE` (order_assignment to delivery_order), 3 `ON DELETE SET NULL`, 7 `NO ACTION`. Oracle has no `ON UPDATE CASCADE` or `RESTRICT`; keys are identity columns that never change.

## 5. Data source

| Item | Value |
|---|---|
| Dataset | Food Delivery Dataset (Gaurav Malik), Kaggle |
| Link | https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset |
| Licence | Kaggle lists it as "Other (specified in description)". The dataset description states no further terms, so the data is used here only for non-commercial academic coursework, with credit to the author (Gaurav Malik) and a link to the source. |
| Downloaded | 12 December 2026 || Kaggle lists it as "Other (specified in description)". The dataset description states no further terms, so the data is used here only for non-commercial academic coursework, with credit to the author (Gaurav Malik) and a link to the source. |
| File | `data/raw/train.csv`, stored unchanged in `data/raw/` |
| Size | 45,593 delivery records x 20 columns, about 7.8 MB, 11 Feb to 6 Apr 2022 |
| Loaded sample | `data/raw/train_sample.csv`: **3,236 orders from 100 riders** (fixed seed 29683) |
| Details | [data/dataset_card.md](data/dataset_card.md) |

Rider IDs are codes, not names; no real person is identified. The data has the text "NaN", trailing spaces and prefixes such as `conditions ` and `(min) `; they are counted in the dataset card and cleaned in Phase IV. **Adaptation for Kigali:** the data comes from Indian cities, so it is used as realistic order and rider activity. Rider capacity per vehicle type (`max_active_orders`) is a design decision, not a field in the original data.

## 6. How to run everything step by step

Use Oracle SQL Developer and press **F5** (Run Script) for every file. Every script starts with a comment header that gives its name, student ID, group, project and the **user it must run as**. Run the steps in this order; each step needs the previous ones. Passwords are never stored in the repository: scripts ask for them with a hidden prompt (`ACCEPT ... HIDE`), and instructions use the placeholder `<your_password>`.

| # | Phase | Scripts (in this order) | Result |
|---|---|---|---|
| 1 | III Create the PDB | `database/setup/01_create_pdb.sql`, `02_create_user.sql`, `03_tablespaces.sql`, `04_archive_log.sql`, `05_verify.sql`, `06_em_express.sql` | PDB `wed_29683_honore_riderlink_db`, user `honore_admin`, 3 tablespaces |
| 2 | IV Tables | `database/ddl/01_create_tables.sql`, `02_constraints.sql`, `03_indexes.sql` | 11 tables, constraints, indexes |
| 3 | IV Load data | `database/dml/05_staging_load.sql` (then import `data/raw/train_sample.csv`, or run `05b_staging_inserts.sql`), `06_clean.sql`, `07_load_tables.sql` | 3,236 orders loaded |
| 4 | IV Views | `database/ddl/04_views.sql` | 5 views |
| 5 | IV Tests and queries | `database/tests/08_constraint_tests.sql`, `09_cascade_tests.sql`, `10_validation.sql`; `queries/q01` to `q05` | constraint and cascade proofs |
| 6 | V PL/SQL | `plsql/setup/00_phase5_setup.sql`, `plsql/packages/01_dispatch_pkg_spec.sql`, `plsql/functions/02` to `06`, `plsql/procedures/07` to `11`, `plsql/packages/12_dispatch_pkg_body.sql`, `plsql/setup/99_verify_compilation.sql` | all objects VALID |
| 7 | V Analytics | `plsql/analytics/13` to `16` | 4 window-function reports |
| 8 | V Tests | `tests/11_test_setup.sql` to `15_test_transactions.sql`, then `16_test_cleanup_and_results.sql` | 87 tests, 0 FAIL |
| 9 | VI Rule and audit | `plsql/setup/20_phase6_setup.sql`, `plsql/triggers/21` to `30`, `plsql/setup/98_verify_phase6_compilation.sql` | 4 triggers enabled |
| 10 | VI Security | `plsql/security/31_security_roles_users.sql` (asks for two passwords), `32_proc_search_riders.sql` | roles `riderlink_reader`, `riderlink_dispatcher`; users `reader_user`, `dispatcher_user` |
| 11 | VI Tests | `tests/20_test_rule_function.sql`, `21_test_rule_triggers.sql`, `22_test_security_injection.sql`; `23_test_privileges_dispatcher.sql` (as `dispatcher_user`), `24_test_privileges_reader.sql` (as `reader_user`) | all PASS |
| 12 | VI Trace and audit | `tests/25_trace_tx1_bulk.sql`, `26_trace_tx2_rowbyrow.sql`, TKPROF, `27_trace_audit_compare.sql`; `queries/q06` to `q08` | trace reports in `trace/` |
| 13 | VII Innovation | `innovation/sql/40_bi_user_and_views.sql`, `41_grant_lookup_tables.sql`, then `tests/28_test_bi_user.sql` (as `bi_user`) | read-only dashboard login, 8 tests PASS |
| 14 | VII Run the app | see [innovation/RUN_STEPS.md](innovation/RUN_STEPS.md) | app on http://localhost:8501 |

Detailed run orders with the screenshot names: [RUN_ORDER.md](RUN_ORDER.md) (Phase IV), [RUN_ORDER_phase5.md](RUN_ORDER_phase5.md), [RUN_ORDER_phase6.md](RUN_ORDER_phase6.md).

**Weekday note.** Since Phase VI, INSERT, UPDATE and DELETE on the protected tables are refused Monday to Friday and on holidays. To re-run the Phase V tests on a weekday, first run `EXEC test_clock_pkg.set_date(DATE '2026-12-12');` in the same worksheet (administrator only) and `EXEC test_clock_pkg.clear_date;` afterwards.

## 7. PL/SQL, triggers and security summary

**Phase V: business logic** (details in [plsql/README.md](plsql/README.md))
- 5 functions (`fn_get_config`, `fn_get_vehicle_capacity`, `fn_get_active_load`, `fn_is_valid_order_code`, `fn_rider_can_accept`)
- 5 procedures with IN, OUT and IN OUT parameters (`proc_register_order`, `proc_assign_rider`, `proc_complete_delivery`, `proc_reassign_order`, `proc_log_denied`)
- package `dispatch_pkg` with an explicit cursor, BULK COLLECT and FORALL; 4 window-function queries; custom exceptions
- 87 recorded tests with expected and actual results: [tests/test_results.md](tests/test_results.md)

**Phase VI: triggers and auditing**
- Rule: **no INSERT, UPDATE or DELETE on weekdays (Monday to Friday) nor on a public holiday**, error `ORA-20101` (weekday) or `ORA-20102` (holiday).
- `fn_check_restriction`, a compound trigger on `DELIVERY_ORDER`, simple triggers on `ORDER_ASSIGNMENT`, `RIDER`, `RESTAURANT`, table `HOLIDAYS` (Rwanda 2026-2027).
- Every attempt, ALLOWED or DENIED, is written by an autonomous procedure to `DML_AUDIT_LOG` with user, table, operation, reason and message, so a denied attempt stays in the log even though the change is rolled back.
- SQL Trace and TKPROF compare a bulk transaction with a row-by-row one: [trace/](trace/).

**Security**
- Least privilege: `riderlink_dispatcher` may execute the procedures and read the reference tables but has no table DML; `riderlink_reader` and `riderlink_bi` read views only.
- `proc_search_riders`: bind variables, a CASE whitelist for the sort column, input check with regular expressions and `DBMS_ASSERT`; attacks are refused with `ORA-20103` and `ORA-20104`.
- Nobody except the administrator can use `test_clock_pkg`, so the date cannot be faked.
- No passwords or secrets are committed; the app reads them from a git-ignored file.

## 8. Innovation: live web app on the Oracle database

A **Python + Streamlit dispatch console** connected to the real PDB with `python-oracledb`. Pages: Dashboard, Register order, Assign rider, Complete delivery, Search riders and Security monitor. The app contains **no business rules**: it only calls the PL/SQL procedures and reads views, so an order registered from the web page on a weekday or holiday is still refused by the Phase VI trigger and logged in `DML_AUDIT_LOG`, which the Security monitor page shows live.

- Documentation, tool versions, connection steps, security design, demo flow: [innovation/README.md](innovation/README.md) and [innovation/RUN_STEPS.md](innovation/RUN_STEPS.md)
- Screenshots: [innovation/screenshots/](innovation/screenshots/)
- Why not Oracle APEX (the Phase 0 plan): APEX is not included in Oracle 21c XE and needs a separate server installation; the Python app gives the same web-on-database design on Windows and macOS.

## 9. Data pipeline

![Data pipeline](docs/pipeline/data_pipeline.png)

Eight stages: data source, quality check and design, database, cleaning and loading, business logic, rules/security/auditing, innovation, final results.

## 10. Challenges and lessons

- **Dirty source data.** The CSV stores numbers, dates and times as text with prefixes and "NaN" values; a staging table plus a logged cleaning script fixed this without touching the raw file.
- **A rule that must survive any tool.** Putting the weekday/holiday rule in triggers meant it also stopped my own admin scripts; the administrator-only test clock solved testing without opening a hole.
- **Audit of a refused change.** A rolled-back insert would erase its own log row; an autonomous-transaction procedure keeps the DENIED record.
- **Secrets.** Early scripts contained passwords; they were replaced by hidden prompts and placeholders.
- **Tool choice.** APEX was not available in Oracle XE on my VM-based setup, so the innovation moved to Streamlit with two least-privilege logins.
- **Testing triggers.** Each trigger was tested with an expected result and an actual result, and failures (missing objects, an inactive trigger) were fixed by re-running scripts in order.

## 11. Future work

- Real-time rider location and automatic assignment suggestions from `dispatch_pkg`.
- Data from Kigali instead of Indian cities, with RWF prices and local area names.
- Oracle APEX or a hosted web layer behind HTTPS, with user login mapped to database roles.
- Scheduled jobs (DBMS_SCHEDULER) to refresh the holiday list and archive old audit rows.
- Alerts when denied attempts spike.

## 12. References

Verify each reference by reading it before submission; remove any you have not read.

- Christie, N., & Ward, H. (2023). Delivering hot food on motorcycles: A mixed method study of the impact of business model on rider behaviour and safety. *Safety Science, 158*, Article 105991. https://doi.org/10.1016/j.ssci.2022.105991
- Garg, A., Ayaan, M., Parekh, S., & Udandarao, V. (2025). *Food delivery time prediction in Indian cities using machine learning models*. arXiv. https://doi.org/10.48550/arXiv.2503.15177
- Yalçınkaya, E., & Areta Hızıroğlu, O. (2024). A comparative analysis of machine learning models for time prediction in food delivery operations. *Artificial Intelligence Theory and Applications, 4*(1), 43-56.
- Malik, G. (n.d.). *Food delivery dataset* [Data set]. Kaggle. https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset
- Wearetech Africa. (2025, December 17). *Vuba Vuba emerges as Rwanda's leading local delivery platform*. https://www.wearetech.africa/en/fils-uk/solutions/vuba-vuba-emerges-as-rwanda-s-leading-local-delivery-platform
- Oracle. (n.d.). *Database PL/SQL language reference*. Oracle Docs. https://docs.oracle.com

---

## Repository structure

```
README.md
data/                raw/ (train.csv, train_sample.csv), dataset_card.md
docs/
  research/          research_log.md
  proposal/          project proposal
  business_process/  diagram (PDF, .drawio) and explanation
  design/            normalization.md, erd.png, erd.dot, data_dictionary.md
  pipeline/          data_pipeline.png
  presentation/      wed_29683_Honore_RiderLink_presentation.pptx
  phase6_report.pdf
database/
  setup/             01_create_pdb.sql ... 06_em_express.sql   (Phase III)
  ddl/               tables, constraints, indexes, views        (Phase IV)
  dml/               staging load, cleaning, table load         (Phase IV)
  tests/             constraint, cascade, validation tests      (Phase IV)
plsql/
  setup/  functions/  procedures/  packages/  analytics/        (Phase V)
  triggers/  security/                                          (Phase VI)
queries/             q01 ... q08
tests/               test scripts and recorded results (Phases V to VII)
trace/               SQL Trace and TKPROF reports
innovation/          README.md, RUN_STEPS.md, app/, sql/, screenshots/
screenshots/         evidence, with the PDB name visible
```
