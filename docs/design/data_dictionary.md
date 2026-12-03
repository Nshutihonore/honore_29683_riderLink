# Data dictionary: physical design (Phase IV)

**Student:** NAYIHIKI Nshuti Honore (ID 29683) · **Group:** Wednesday (wed) · **Course:** INSY 8311 Database Development with PL/SQL (AUCA)
**Project:** RiderLink: Order Tracking and Rider Assignment for Food Delivery in Kigali

This extends the Phase II dictionary. Phase II gave the logical design with no data types; this file adds the **Oracle data types, sizes and constraints**, explains **why each table and column exists**, shows that every table is in **Third Normal Form (3NF)**, and records the **foreign-key rules**. The ERD is `erd.png` (source `erd.dot`). The ERD, this file and the scripts `database/ddl/01_create_tables.sql` and `02_constraints.sql` were all generated from one list of tables, so they match exactly.

**Contents:** 1 Naming convention · 2 What changed since Phase II · 3 Tables · 4 Referential actions · 5 Indexes · 6 Views · 7 Staging and cleaning

## 1. Naming convention

| Object | Pattern | Example |
|---|---|---|
| Primary key | `pk_<table>` | `pk_rider` |
| Foreign key | `fk_<child>_<parent>` | `fk_rider_service_city` |
| Unique | `uq_<table>_<column(s)>` | `uq_rider_rider_code` |
| Check | `ck_<table>_<column>` | `ck_order_assignment_rider_rating` |
| Not null (my addition, so no `SYS_C...` name appears) | `nn_<table>_<column>` | `nn_rider_city_code` |
| Index | `idx_<table>_<column>` | `idx_delivery_order_restaurant_id` |
| View | `vw_<purpose>` | `vw_daily_summary` |

Oracle 21c allows names up to 128 characters, so the full table names are used.

## 2. What changed since Phase II

- **Data types and sizes** were added to every column (Phase II was logical only).
- **Keys:** lookup tables, RIDER, RESTAURANT, VEHICLE_TYPE, ORDER_ASSIGNMENT and AUDIT_LOG use an identity surrogate key. SERVICE_CITY (`city_code`) and DELIVERY_ORDER (`order_id`) keep their natural codes from the data, because those codes are already unique and stable.
- **Times** are stored as `DATE` values that include the day (`time_ordered`, `picked_up_time`). The raw file has the time only, so a pickup after midnight needed the next day; with a full date the pickup is never before the order.
- **Capacity values** for `max_active_orders` were chosen: motorcycle 3, scooter 2, electric_scooter 2, bicycle 1 (my design values, the raw file has none).
- **Extra constraints** that protect the data were added (CHECK on dates, ranges and status values, UNIQUE combinations, DEFAULT values).
- **Data volume:** the load uses a sample of the raw file: 100 rider codes chosen at random and all of their orders (3,236 rows). This keeps the import fast and still holds well over 500 orders. The full 45,593-row file stays in `data/raw/train.csv`.
- **Restaurant location 0, 0:** 211 sample rows (about 6.5%) come with latitude and longitude 0 because the location was missing. They are kept as one restaurant row with location 0, 0 (meaning "location unknown") instead of being dropped, so no order is lost. This is a limitation of the dataset.
- **Negative coordinates** in the raw file are sign errors (all cities lie north and east), so the sign is removed in cleaning.

## 3. Tables

11 tables. Creation and load order is parent first: SERVICE_CITY, VEHICLE_TYPE, RESTAURANT, AREA_TYPE, WEATHER_CONDITION, TRAFFIC_LEVEL, ORDER_TYPE, RIDER, DELIVERY_ORDER, ORDER_ASSIGNMENT, AUDIT_LOG.

### 3.1 SERVICE_CITY

**Purpose.** Stores the cities where riders work. In the raw file the city is hidden inside the rider code (INDORES13DEL02 starts with INDO), so it becomes its own table.

**Normalization (3NF).** 3NF. city_name depends only on city_code. It was split out of RIDER to remove the transitive dependency rider_code -> city_code -> city_name.

**Keys.** Natural key city_code (a short code such as INDO). It is already unique, never changes and is short, so a surrogate number would add nothing. city_name is also unique when it is filled in.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| city_code | VARCHAR2(10) | No | PK (pk_service_city); CK (ck_service_city_city_code); NOT NULL (nn_service_city_city_code) | Short city code taken from the rider code (INDO, BANG, MUM). It identifies the city, so it is the primary key. |
| city_name | VARCHAR2(40) | Yes | none | Full city name. NULL because the raw file has no city names; I filled the known ones from the code (an assumption, see the README). |

### 3.2 VEHICLE_TYPE

**Purpose.** Stores the kinds of vehicle and the number of open orders a rider on that vehicle may hold. The capacity trigger in a later phase reads max_active_orders from here.

**Normalization (3NF).** 3NF. max_active_orders depends on the vehicle type, not on a single delivery, so it lives here once instead of being repeated in every assignment (transitive dependency removed).

**Keys.** Surrogate key vehicle_type_id (identity). type_name is UNIQUE so the same vehicle cannot be entered twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| vehicle_type_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_vehicle_type_vehicle_type_id) | Surrogate primary key, generated by Oracle; ORDER_ASSIGNMENT points to it. |
| type_name | VARCHAR2(20) | No | UQ (uq_vehicle_type_type_name); CK (ck_vehicle_type_type_name); NOT NULL (nn_vehicle_type_type_name) | Name of the vehicle: motorcycle, scooter, electric_scooter or bicycle. Unique so each type has one row; CHECK keeps it to the four known values. |
| max_active_orders | NUMBER(2) | No | CK (ck_vehicle_type_max_active_orders); NOT NULL (nn_vehicle_type_max_active_orders) | Largest number of open orders a rider on this vehicle may carry. Not in the raw file; it is my design value (motorcycle 3, scooter 2, electric_scooter 2, bicycle 1). CHECK 1 to 10 blocks zero or absurd limits. |

### 3.3 RESTAURANT

**Purpose.** Stores each restaurant. The raw file has no restaurant name or id, so a restaurant is identified by its location (latitude and longitude).

**Normalization (3NF).** 3NF. The coordinates describe the restaurant, not the order, and one restaurant serves many orders, so they were moved out of DELIVERY_ORDER (transitive dependency order -> restaurant -> location removed).

**Keys.** Surrogate key restaurant_id (identity), because a pair of decimal numbers is a poor key for foreign keys. The pair (latitude, longitude) is UNIQUE so one place cannot be stored twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| restaurant_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_restaurant_restaurant_id) | Surrogate primary key; DELIVERY_ORDER points to it. |
| latitude | NUMBER(9,6) | No | UQ with longitude (uq_restaurant_latitude_longitude); CK (ck_restaurant_latitude); NOT NULL (nn_restaurant_latitude) | Latitude of the restaurant, 6 decimals as in the raw file (about 10 cm). CHECK between -90 and 90. The value 0 means the raw file had no location (see README). |
| longitude | NUMBER(9,6) | No | UQ with latitude (uq_restaurant_latitude_longitude); CK (ck_restaurant_longitude); NOT NULL (nn_restaurant_longitude) | Longitude of the restaurant. CHECK between -180 and 180. Unique together with latitude. |

### 3.4 AREA_TYPE

**Purpose.** Lookup of the kind of area an order was delivered in (raw column City: Metropolitan, Urban, Semi-Urban).

**Normalization (3NF).** 3NF. Three text values that repeated in thousands of orders became one lookup row each.

**Keys.** Surrogate key area_type_id (identity); area_name is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| area_type_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_area_type_area_type_id) | Surrogate primary key. |
| area_name | VARCHAR2(20) | No | UQ (uq_area_type_area_name); CK (ck_area_type_area_name); NOT NULL (nn_area_type_area_name) | Metropolitan, Urban or Semi-Urban. Unique, and CHECK limits it to these three, so spelling variants such as Metropolitian cannot come back. |

### 3.5 WEATHER_CONDITION

**Purpose.** Lookup of the weather at order time (Sunny, Cloudy, Fog, Stormy, Windy, Sandstorms).

**Normalization (3NF).** 3NF. Six repeated text values moved to a lookup; the order stores only weather_id.

**Keys.** Surrogate key weather_id (identity); weather_name is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| weather_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_weather_condition_weather_id) | Surrogate primary key. |
| weather_name | VARCHAR2(20) | No | UQ (uq_weather_condition_weather_name); CK (ck_weather_condition_weather_name); NOT NULL (nn_weather_condition_weather_name) | Weather text without the raw prefix 'conditions '. Unique; CHECK limits it to the six known values. |

### 3.6 TRAFFIC_LEVEL

**Purpose.** Lookup of the road traffic level at order time (Low, Medium, High, Jam).

**Normalization (3NF).** 3NF. Four repeated text values moved to a lookup.

**Keys.** Surrogate key traffic_id (identity); level_name is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| traffic_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_traffic_level_traffic_id) | Surrogate primary key. |
| level_name | VARCHAR2(20) | No | UQ (uq_traffic_level_level_name); CK (ck_traffic_level_level_name); NOT NULL (nn_traffic_level_level_name) | Low, Medium, High or Jam. Unique; CHECK limits it to these four. |

### 3.7 ORDER_TYPE

**Purpose.** Lookup of what kind of food was ordered (Snack, Meal, Drinks, Buffet).

**Normalization (3NF).** 3NF. Four repeated text values moved to a lookup.

**Keys.** Surrogate key order_type_id (identity); type_name is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| order_type_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_order_type_order_type_id) | Surrogate primary key. |
| type_name | VARCHAR2(20) | No | UQ (uq_order_type_type_name); CK (ck_order_type_type_name); NOT NULL (nn_order_type_type_name) | Snack, Meal, Drinks or Buffet. Unique; CHECK limits it to these four. |

### 3.8 RIDER

**Purpose.** Stores each delivery rider, identified in the raw data by a rider code such as INDORES13DEL02.

**Normalization (3NF).** 3NF. Only facts about the rider stay here. Age, rating and vehicle changed from delivery to delivery in the data (1,320 of 1,320 rider codes show more than one age), so they belong to ORDER_ASSIGNMENT, not to the rider.

**Keys.** Surrogate key rider_id (identity). rider_code is the natural identifier from the file, kept UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| rider_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_rider_rider_id) | Surrogate primary key; used by ORDER_ASSIGNMENT and AUDIT_LOG. |
| rider_code | VARCHAR2(30) | No | UQ (uq_rider_rider_code); CK (ck_rider_rider_code); NOT NULL (nn_rider_rider_code) | Rider code from the raw file. Unique; CHECK requires the pattern CITY + RES + digits + DEL + digits, which catches typing errors. |
| city_code | VARCHAR2(10) | No | FK → SERVICE_CITY (fk_rider_service_city, NO ACTION); NOT NULL (nn_rider_city_code) | City the rider works in (foreign key to SERVICE_CITY). Required, because every rider code starts with a city. |

### 3.9 DELIVERY_ORDER

**Purpose.** Stores one food-delivery order, one row for each row of the raw file: when it was placed, where it goes, and the conditions at that time.

**Normalization (3NF).** 3NF. Everything here depends on order_id alone. Restaurant, order type, area, weather and traffic are references to their own tables, so no text value repeats and no non-key column depends on another non-key column.

**Keys.** Natural key order_id, the order code from the raw file (for example 0x4607). It is unique in all 45,593 raw rows and is the code the business uses, so it stays as the key.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| order_id | VARCHAR2(12) | No | PK (pk_delivery_order); CK (ck_delivery_order_order_id); NOT NULL (nn_delivery_order_order_id) | Order code from the raw ID column. Primary key; CHECK requires the form 0x followed by hexadecimal digits. |
| restaurant_id | NUMBER(10) | No | FK → RESTAURANT (fk_delivery_order_restaurant, NO ACTION); NOT NULL (nn_delivery_order_restaurant_id) | Restaurant that prepares the order (FK to RESTAURANT). Required: an order always has a restaurant. |
| order_type_id | NUMBER(10) | No | FK → ORDER_TYPE (fk_delivery_order_order_type, NO ACTION); NOT NULL (nn_delivery_order_order_type_id) | Kind of food ordered (FK to ORDER_TYPE). Required: the raw file has no missing values here. |
| area_type_id | NUMBER(10) | Yes | FK → AREA_TYPE (fk_delivery_order_area_type, ON DELETE SET NULL) | Area type of the delivery (FK to AREA_TYPE). NULL when the raw value was NaN (missing). |
| weather_id | NUMBER(10) | Yes | FK → WEATHER_CONDITION (fk_delivery_order_weather_condition, ON DELETE SET NULL) | Weather at order time (FK to WEATHER_CONDITION). NULL when unknown. |
| traffic_id | NUMBER(10) | Yes | FK → TRAFFIC_LEVEL (fk_delivery_order_traffic_level, ON DELETE SET NULL) | Traffic at order time (FK to TRAFFIC_LEVEL). NULL when unknown. |
| order_date | DATE | No | CK (ck_delivery_order_time_ordered); NOT NULL (nn_delivery_order_order_date) | Day the order was placed, converted from text such as 19-03-2022. Required in every raw row. |
| time_ordered | DATE | Yes | CK (ck_delivery_order_time_ordered) | Date and time the order was placed. NULL when the raw time was NaN. CHECK: its date part must equal order_date. |
| dest_latitude | NUMBER(9,6) | No | CK (ck_delivery_order_dest_latitude); NOT NULL (nn_delivery_order_dest_latitude) | Latitude of the delivery address. CHECK between -90 and 90. |
| dest_longitude | NUMBER(9,6) | No | CK (ck_delivery_order_dest_longitude); NOT NULL (nn_delivery_order_dest_longitude) | Longitude of the delivery address. CHECK between -180 and 180. |
| is_festival | CHAR(1) | Yes | CK (ck_delivery_order_is_festival); DEFAULT 'N' | Y or N: was it a festival day. NULL when unknown; DEFAULT 'N' for new orders. CHECK allows only Y or N (the raw words Yes and No are converted). |
| status | VARCHAR2(10) | No | CK (ck_delivery_order_status); NOT NULL (nn_delivery_order_status); DEFAULT 'NEW' | Where the order is in the dispatch process. Not in the raw file. DEFAULT 'NEW'; CHECK limits it to NEW, CONFIRMED, REJECTED, ASSIGNED, DELIVERED. Raw rows are loaded as DELIVERED. |

### 3.10 ORDER_ASSIGNMENT

**Purpose.** Junction table. It links an order to the rider and vehicle that deliver it, and keeps the facts that belong to that one delivery (rider age and rating at the time, pickup time, minutes taken). It resolves the many-to-many relationship between RIDER and DELIVERY_ORDER, and RIDER and VEHICLE_TYPE.

**Normalization (3NF).** 3NF. Each non-key column depends on the assignment as a whole (the pair order + rider): I tested age, rating and vehicle against the rider alone and they do not depend on it. The vehicle capacity is not stored here but in VEHICLE_TYPE.

**Keys.** Surrogate key assignment_id (identity), so that a reassigned order can have several rows. The pair (order_id, rider_id) is UNIQUE so the same rider cannot be assigned the same order twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| assignment_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_order_assignment_assignment_id) | Surrogate primary key. |
| order_id | VARCHAR2(12) | No | FK → DELIVERY_ORDER (fk_order_assignment_delivery_order, ON DELETE CASCADE); UQ with rider_id (uq_order_assignment_order_id_rider_id); NOT NULL (nn_order_assignment_order_id) | Order being delivered (FK to DELIVERY_ORDER). Required. |
| rider_id | NUMBER(10) | No | FK → RIDER (fk_order_assignment_rider, NO ACTION); UQ with order_id (uq_order_assignment_order_id_rider_id); NOT NULL (nn_order_assignment_rider_id) | Rider delivering it (FK to RIDER). Required. |
| vehicle_type_id | NUMBER(10) | No | FK → VEHICLE_TYPE (fk_order_assignment_vehicle_type, NO ACTION); NOT NULL (nn_order_assignment_vehicle_type_id) | Vehicle used for this delivery (FK to VEHICLE_TYPE). Required. |
| vehicle_condition | NUMBER(1) | No | CK (ck_order_assignment_vehicle_condition); NOT NULL (nn_order_assignment_vehicle_condition) | Condition score of the vehicle, 0 to 3 as in the raw file. CHECK 0 to 3. |
| rider_age | NUMBER(3) | Yes | CK (ck_order_assignment_rider_age) | Rider age recorded with this delivery. NULL when missing or invalid (under 18). CHECK 18 to 70. |
| rider_rating | NUMBER(2,1) | Yes | CK (ck_order_assignment_rider_rating) | Rider rating recorded with this delivery. NULL when missing or impossible (the raw file has values above 5). CHECK 1 to 5. |
| picked_up_time | DATE | Yes | none | Date and time the rider picked up the food; the date is moved to the next day when pickup is after midnight. NULL until pickup. |
| other_deliveries | NUMBER(1) | Yes | CK (ck_order_assignment_other_deliveries); DEFAULT 0 | Number of other deliveries carried at the same time (raw multiple_deliveries). NULL when unknown; DEFAULT 0; CHECK 0 to 3. |
| time_taken_min | NUMBER(3) | Yes | CK (ck_order_assignment_time_taken_min) | Minutes the delivery took, without the raw prefix '(min) '. NULL until delivered. CHECK greater than 0. |

### 3.11 AUDIT_LOG

**Purpose.** Records every attempt to assign a rider to an order and whether it was allowed or denied. It stays empty in this phase; the capacity trigger of a later phase writes to it.

**Normalization (3NF).** 3NF. Each row is one event, and every column describes that event only.

**Keys.** Surrogate key log_id (identity), because the same order and rider can be tried many times.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| log_id | NUMBER(10) | No | PK, identity; NOT NULL (nn_audit_log_log_id) | Surrogate primary key. |
| order_id | VARCHAR2(12) | No | FK → DELIVERY_ORDER (fk_audit_log_delivery_order, NO ACTION); NOT NULL (nn_audit_log_order_id) | Order the attempt was for (FK to DELIVERY_ORDER). Required. |
| rider_id | NUMBER(10) | No | FK → RIDER (fk_audit_log_rider, NO ACTION); NOT NULL (nn_audit_log_rider_id) | Rider the attempt was for (FK to RIDER). Required. |
| outcome | VARCHAR2(10) | No | CK (ck_audit_log_outcome); NOT NULL (nn_audit_log_outcome) | ALLOWED or DENIED. CHECK limits it to these two. |
| reason | VARCHAR2(100) | Yes | none | Short reason, for example 'rider at capacity'. Optional. |
| logged_at | TIMESTAMP | No | NOT NULL (nn_audit_log_logged_at); DEFAULT SYSTIMESTAMP | When the attempt happened; filled automatically by DEFAULT SYSTIMESTAMP. |

### 3.12 Many-to-many relationships resolved by a junction table

- **RIDER ↔ DELIVERY_ORDER:** a rider delivers many orders over time, and an order can have more than one rider if the first assignment is cancelled. The junction table is **ORDER_ASSIGNMENT**.
- **RIDER ↔ VEHICLE_TYPE:** a rider used several vehicle types in the data and each type is used by many riders. The same junction table, ORDER_ASSIGNMENT, records which vehicle was used for each delivery.

## 4. Referential actions (delete and update rules)

### 4.1 The rules Oracle supports

| Rule | Oracle support | What happens to the child rows when the parent row is deleted | When and why I apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | The child rows are deleted automatically together with the parent. | When a child row has no meaning without its parent, such as the assignment of one order. It keeps data tidy, but one delete can remove many rows, so I never use it where history must be kept. |
| ON DELETE SET NULL | Supported; the foreign-key column must allow NULL | The child rows stay, and their foreign-key column becomes NULL. | When the child is still valuable on its own and the link is only descriptive, such as the weather of an order. The order is kept and only the link is cleared. |
| NO ACTION (Oracle's default; no clause is written) | Supported | The delete is refused with ORA-02292 as long as child rows exist; nothing changes. | When the parent is shared or the child is history, so a person must deliberately deal with the children first (a rider with deliveries, a restaurant with orders, the audit log). |
| RESTRICT | Not supported as a keyword (it exists in MySQL and PostgreSQL) | Not available. NO ACTION gives the same result in Oracle. | I use NO ACTION wherever MySQL would use RESTRICT. |
| ON UPDATE CASCADE | Not supported in Oracle (available in MySQL, PostgreSQL, SQL Server) | Not available. A parent key that has children cannot be changed. | See 4.3. |

### 4.2 Foreign-key decision table (every foreign key)

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_rider_service_city | RIDER | SERVICE_CITY | NO ACTION | A city that still has riders must not be deleted; the riders would be left without a city. |
| fk_delivery_order_restaurant | DELIVERY_ORDER | RESTAURANT | NO ACTION | Order history must never be lost, so a restaurant with orders cannot be deleted. |
| fk_delivery_order_order_type | DELIVERY_ORDER | ORDER_TYPE | NO ACTION | An order type that is in use cannot be removed; the order would lose what was ordered. |
| fk_delivery_order_area_type | DELIVERY_ORDER | AREA_TYPE | ON DELETE SET NULL | The area is only a descriptive detail (already optional). If the lookup row is removed the order stays and the area becomes unknown. |
| fk_delivery_order_weather_condition | DELIVERY_ORDER | WEATHER_CONDITION | ON DELETE SET NULL | Weather is optional context. Removing a weather value keeps the order and marks the weather unknown. |
| fk_delivery_order_traffic_level | DELIVERY_ORDER | TRAFFIC_LEVEL | ON DELETE SET NULL | Traffic is optional context. Removing a level keeps the order and marks the traffic unknown. |
| fk_order_assignment_delivery_order | ORDER_ASSIGNMENT | DELIVERY_ORDER | ON DELETE CASCADE | An assignment has no meaning without its order, so deleting an order removes its assignments. |
| fk_order_assignment_rider | ORDER_ASSIGNMENT | RIDER | NO ACTION | A rider with delivery history cannot be deleted; the history of who delivered what must stay. |
| fk_order_assignment_vehicle_type | ORDER_ASSIGNMENT | VEHICLE_TYPE | NO ACTION | A vehicle type in use cannot be deleted; old assignments would lose their vehicle. |
| fk_audit_log_delivery_order | AUDIT_LOG | DELIVERY_ORDER | NO ACTION | The audit trail must survive: an order that has log entries cannot be deleted by accident. |
| fk_audit_log_rider | AUDIT_LOG | RIDER | NO ACTION | The audit trail must survive: a rider that has log entries cannot be deleted. |

Summary: 1 × ON DELETE CASCADE, 3 × ON DELETE SET NULL, 7 × NO ACTION. Order and delivery history is never deleted by accident: CASCADE is used only for the assignment rows of a deleted order, and SET NULL only for optional descriptive details. The three rules are demonstrated in `database/tests/09_cascade_tests.sql`.

### 4.3 How key updates are handled without ON UPDATE CASCADE

Oracle cannot pass a changed primary key down to child rows, so keys are not changed at all. The surrogate keys are `GENERATED ALWAYS AS IDENTITY`, so Oracle refuses any update of them. The two natural keys (`city_code`, `order_id`) are stable codes that are never edited, and Oracle refuses to change one while child rows exist (ORA-02292). If a natural key ever had to change, the safe way is three steps in one transaction: insert the new parent row, update the child rows to point to it, then delete the old parent row. A foreign key declared DEFERRABLE would also allow it, but this project does not need that.

## 5. Indexes

Every foreign key column is indexed, because Oracle does not do this itself; without the index, joins are slower and a parent delete (especially with CASCADE or SET NULL) scans and locks the whole child table. All indexes are stored in the `riderlink_idx` tablespace. Primary key and unique constraints get their own unique indexes in the same tablespace.

| Index | Table | Column(s) | Kind | Why |
|---|---|---|---|---|
| idx_rider_city_code | RIDER | city_code | fk | Foreign key to SERVICE_CITY; speeds 'riders of a city' and parent deletes. |
| idx_delivery_order_restaurant_id | DELIVERY_ORDER | restaurant_id | fk | Foreign key to RESTAURANT; used by 'orders of a restaurant' and by joins. |
| idx_delivery_order_order_type_id | DELIVERY_ORDER | order_type_id | fk | Foreign key to ORDER_TYPE; used by reports per order type. |
| idx_delivery_order_area_type_id | DELIVERY_ORDER | area_type_id | fk | Foreign key to AREA_TYPE; ON DELETE SET NULL scans this column. |
| idx_delivery_order_weather_id | DELIVERY_ORDER | weather_id | fk | Foreign key to WEATHER_CONDITION; ON DELETE SET NULL scans this column. |
| idx_delivery_order_traffic_id | DELIVERY_ORDER | traffic_id | fk | Foreign key to TRAFFIC_LEVEL; ON DELETE SET NULL scans this column. |
| idx_order_assignment_rider_id | ORDER_ASSIGNMENT | rider_id | fk | Foreign key to RIDER; the capacity rule counts a rider's open assignments by this column. |
| idx_order_assignment_vehicle_type_id | ORDER_ASSIGNMENT | vehicle_type_id | fk | Foreign key to VEHICLE_TYPE; used by reports per vehicle. |
| idx_audit_log_order_id | AUDIT_LOG | order_id | fk | Foreign key to DELIVERY_ORDER; protects the parent delete from scanning the whole log. |
| idx_audit_log_rider_id | AUDIT_LOG | rider_id | fk | Foreign key to RIDER; same reason. |
| idx_delivery_order_order_date_status | DELIVERY_ORDER | order_date, status | composite | Dispatchers filter by day and status together ('today's NEW orders'); one composite index serves both columns. |
| idx_delivery_order_order_hour | DELIVERY_ORDER | TO_CHAR(time_ordered, 'HH24') | function-based | Reports group orders by hour of day; the index lets Oracle use the computed hour without calculating it for every row. |
| idx_service_city_upper_city_name | SERVICE_CITY | UPPER(city_name) | unique function-based | Users type city names in any case; this unique index makes searches case-insensitive and stops 'Pune' and 'PUNE' being stored as two cities. |
| (leading column of uq_order_assignment_order_id_rider_id) | ORDER_ASSIGNMENT | order_id | unique | The foreign key to DELIVERY_ORDER is covered by this unique index, so no separate index is needed. |

**Execution plan before and after.** `queries/q05_index_plan.sql` drops `idx_delivery_order_restaurant_id`, shows the plan of "all orders of one restaurant" (a full scan of DELIVERY_ORDER), creates the index and shows the plan again (an index range scan). The screenshots are `screenshots/phase4/q05_plan_before.png` and `q05_plan_after.png`.

## 6. Views

| View | Kind | What it is for |
|---|---|---|
| vw_order_details | Reporting (joins 10 tables) | One readable row per order with restaurant, type, area, weather, traffic, rider, city and vehicle. |
| vw_daily_summary | Summary, GROUP BY day | Orders, average and slowest delivery time and festival orders per day. |
| vw_city_workload | Summary, GROUP BY city | Riders, deliveries and average minutes per city, to see where capacity is short. |
| vw_rider_performance | Summary, **WITH READ ONLY** | Deliveries, average time and rating per rider. I used READ ONLY because it is a summary; nobody should insert, update or delete through it. |
| vw_delivered_orders | **WITH CHECK OPTION** | Delivered orders. Rows can be changed through it, but only so that they stay delivered; a change to another status is rejected (ORA-01402). |

## 7. Staging and cleaning

Raw data is loaded into `STG_FOOD_DELIVERY`, where every column is text so that no row is rejected. Cleaning is done on a copy, `STG_CLEAN`, so the raw load stays untouched. Each step writes its row count to `CLEAN_LOG`.

| Step | What it does |
|---|---|
| 1 | Trim leading and trailing spaces and carriage returns in all 20 columns. |
| 2 | Remove the prefixes `conditions ` (weather) and `(min) ` (time taken). |
| 3 | Turn the text `NaN` into a real NULL. |
| 4 | Merge the spelling variant `Metropolitian` into `Metropolitan`. |
| 5 | Remove duplicate order IDs (the data has none). |
| 6 | Convert Festival `Yes` / `No` to `Y` / `N`. |
| 7 | Derive `city_code` from the rider code. |
| 8 | Convert order date, order time and pickup time from text to DATE. |
| 9 | Move the pickup date to the next day when the pickup is after midnight. |
| 10 | Convert text to numbers (age, rating, coordinates, vehicle condition, other deliveries, minutes). |
| 11 | Remove the minus sign from negative coordinates (sign error). |
| 12 | Set rider age to NULL when it is outside 18 to 70. |
| 13 | Set rider rating to NULL when it is outside 1 to 5. |

The number of rows changed by each step is in `CLEAN_LOG` and in the screenshot `screenshots/phase4/06_clean_log.png`.
