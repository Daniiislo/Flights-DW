# ✈️ Flight Analytics Data Warehouse & Business Intelligence System

> A full-stack Business Intelligence system built on US domestic flight data — featuring a complete ETL pipeline (CSV → Source → Stage → NDS → DDS), OLAP Cube, MDX analytics, Power BI dashboards, and automated orchestration with Apache Airflow.

---

## 📌 Project Overview

This project constructs an end-to-end **Business Intelligence system** for analyzing US domestic flight performance. The system ingests raw flight data, processes it through a multi-layer data warehouse architecture, and exposes insights via interactive Power BI dashboards — including a **flight delay prediction module**.

**Key questions answered:**
- Which airlines have the best on-time performance (OTP)?
- What causes flight delays, and when are they worst?
- Which airports are most prone to delays or cancellations?
- What is the probability that a given flight will be delayed?

---

## 🏗️ Architecture

```
CSV Files
   │
   ▼
Source DB  ──►  Stage DB  ──►  NDS (Normalized)  ──►  DDS (Star Schema)
                                                           │
                                                           ▼
                                                     OLAP Cube (SSAS)
                                                           │
                                                           ▼
                                                   Power BI Dashboards
```

**Technology Stack:**
| Layer | Technology |
|---|---|
| ETL | SQL Server Integration Services (SSIS) |
| Data Warehouse | SQL Server (NDS + DDS) |
| OLAP | SQL Server Analysis Services (SSAS) |
| Query Language | MDX |
| Visualization | Power BI |
| Orchestration | Apache Airflow |

---

## 📂 Data Sources

| File | Description |
|---|---|
| `airlines.csv` | IATA airline codes and full airline names |
| `airports.csv` | Airport codes, names, city, state, coordinates |
| `flights_batch_1/2/3.csv` | Flight records with departure/arrival times, delays, cancellation reasons, and delay breakdowns |

**Flight data includes:** scheduled vs. actual departure/arrival times, delay breakdowns by cause (airline, weather, air system, security, late aircraft), cancellation flags and reasons, diversion flags, taxi times, and air time.

---

## 🗄️ Data Warehouse Design

### Layer 1 — Stage
Raw source data loaded with minimal transformation; retains original schema for auditability.

### Layer 2 — NDS (Normalized Data Store)
Fully normalized 3NF schema with surrogate keys and source tracking:
- `Airlines_NDS` — Airline dimension with IATA codes
- `Airports_NDS` — Airport dimension with geolocation
- `Flights_NDS` — Central flight fact table with foreign keys to airlines and airports
- `SourceSystem` — Tracks data origin for lineage

### Layer 3 — DDS (Dimensional Data Store / Star Schema)
Optimized for OLAP queries:

**Fact Table:**
- `Fact_Flights` — One row per flight; stores all quantitative measures (delays by type, elapsed time, distance, taxi times)

**Dimension Tables:**
| Dimension | SCD Type | Description |
|---|---|---|
| `Dim_Date` | Static | Day, Month, Quarter, Year, Season, IsWeekend |
| `Dim_Airlines` | Type 2 | Airline name history tracked over time |
| `Dim_Airports` | Type 1 | Airport attributes updated in place |
| `Dim_TimeBuckets` | Static | Hour-of-day grouped into business time buckets (Morning Peak, Evening, Late Night, etc.) |
| `Dim_FlightStatus` | Static | OTP / Delayed / Cancelled / Diverted + cancellation reason |

**Dimension Hierarchies:**
- **Date:** Year → Quarter → Month → Day / Year → Season → Month
- **Airport:** Country → State → City → Airport
- **Time Bucket:** Type → Bucket → Hour of Day
- **Flight Status:** Status → Cancellation Reason

---

## 🔄 ETL Pipeline

Built with **SSIS packages** across four stages:

### CSV → Source
- Add `created_at` / `updated_at` timestamps
- Normalize data types (Unicode → ANSI, trim whitespace)
- Upsert logic: lookup existing records → update matches, insert new

### Source → Stage
- Truncate and reload with metadata watermarking (LSET/CET tracking)

### Stage → NDS
- **Data Quality checks** (invalid IATA codes, null columns, out-of-range coordinates, invalid time formats, logical consistency of flight status fields)
- Violated rows routed to `DQ_RowRejected` and summarized in `DQ_ErrorLog`
- Lookup surrogate keys; insert new / update existing records

### NDS → DDS
- Populate `Dim_Airlines` (SCD Type 2 — expire old row, insert new on name change)
- Populate `Dim_Airports` (SCD Type 1 — update in place)
- Populate `Fact_Flights` via multi-dimensional key lookups (DateKey, AirlineKey, OriginAirportKey, DestinationAirportKey, TimeBucketKey)

---

## 📊 OLAP Cube & MDX Analytics

**SSAS Cube:** `FLIGHT_DDS`

**Calculated Measures (25 total):**

| Measure | Description |
|---|---|
| `Total_Flights` | Total flight count |
| `OTP_Flights` | Flights arriving on time (≤15 min delay) |
| `DelayFlights` | Flights delayed >15 minutes |
| `PercentageOfOTP` | On-time performance rate |
| `DelayOver15mRate` | Rate of flights delayed >15 min |
| `Cancellation_Rate` | Flight cancellation rate |
| `AvgDelay` | Average delay across all flights |
| `AvgDelayIfDelay` | Average delay for delayed flights only |
| `ProbalyDelay` | Probability a flight will be delayed |
| `DivertRate` | Diversion rate |
| `AvgAirlineDelay` / `AvgWeatherDelay` / `AvgSecurityDelay` / `AvgAirSystemDelay` / `AvgLateAirCraftDelay` | Average delay by cause (delayed flights only) |
| `NoAirport` / `NoAirline` | Distinct airport and airline counts |

**Sample MDX Queries:**
- Total flights by Month / Quarter / Year
- Top 5 airlines by flight volume (`TOPCOUNT`)
- OTP rate per airline (`WITH MEMBER ... IIF`)
- Cancellation rate by reason (A/B/C)
- Average departure/arrival delay by origin/destination airport

---

## 📈 Power BI Dashboards

### Tab 1 — Overview
High-level KPIs for management: total flights, airlines, airports, OTP rate, delay rate, cancellation rate, average delay. Charts: Top 5 airlines, flights by quarter/season/day-of-week.
<img width="1252" height="702" alt="image" src="https://github.com/user-attachments/assets/63932244-e0b9-49c3-afb4-9e20c80594e8" />


### Tab 2 — Reason Delay
Operational deep-dive: delay breakdown by cause (airline, weather, air system, late aircraft, security), time-of-day analysis, trend over months, top airports by delay probability.

<img width="1250" height="706" alt="image" src="https://github.com/user-attachments/assets/dab9be8c-6950-4bd5-abc2-f6b0acc3b320" />



> **Key insights:** 18% of flights delayed >15 min · Late aircraft & airline issues dominate delay causes · Evening slots have the highest average delay (7.4 min)

---

### Tab 3 — Airline Reliability
Customer-facing view: OTP%, delay probability, cancellation rate, average arrival/departure delay per airline. Includes a delay rate vs. average delay scatter plot.

<img width="1251" height="708" alt="image" src="https://github.com/user-attachments/assets/694d592d-de61-4e36-b7d6-90593ae7e2a8" />


> **Key insights:** Hawaiian Airlines leads with 88% OTP · Departure delay (38%) is the largest single delay contributor · Top 5 airlines collectively maintain 84% OTP

---

### Tab 4 — Forecast Possibility of Flight Delay
**Prediction tool** using a decision-tree model. Users select origin airport, destination, airline, departure month, and time bucket to get:
- Probability of delay (>15 min)
- Estimated departure and arrival delay
- Delay breakdown by cause (late aircraft, air system, airline, weather, security)

<img width="1242" height="708" alt="image" src="https://github.com/user-attachments/assets/da31afd5-9143-4ad5-a359-63b5d9796b30" />

> Default: 50% probability for route/time combinations with no historical data. Analysis based on 61,754 historical records.

---

## ⚙️ Pipeline Automation — Apache Airflow

Four DAGs scheduled **daily** in Airflow v2.10.2:

| DAG | Description |
|---|---|
| `ssis_airlines2nds_package` | Airlines: CSV → Source → Stage → NDS |
| `ssis_airports2nds_package` | Airports: CSV → Source → Stage → NDS |
| `ssis_flights2nds_package` | Flights: CSV → Source → Stage → NDS |
| `ssis_nds2dds_package` | NDS → DDS (all dimensions + fact) |

---

## 🧪 Data Quality Framework

Three-table DQ system:

| Table | Purpose |
|---|---|
| `DQ_Rules` | Rule registry (code, table, column, expression, severity, active flag) |
| `DQ_RowRejected` | Individual rejected rows stored as JSON with error codes |
| `DQ_ErrorLog` | Batch-level error summary (error count per source/target pair per run) |

**Validation rules include:** null checks, IATA code format (2-char airlines, 3-char airports), coordinate range validation, HHMM time format checks, logical consistency (e.g., cancelled flights must have null departure time), `DAY_OF_WEEK` range (1–7), `ELAPSED_TIME = TAXI_OUT + AIR_TIME + TAXI_IN`.
