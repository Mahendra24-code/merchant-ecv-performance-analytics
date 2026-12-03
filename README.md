# merchant-ecv-performance-analytics
End-to-end Expansion Charge Volume (ECV) performance reporting, cohort target-setting, and forecasting pipeline built with SQL, Python, and Power BI.

# Merchant Charge Volume & Expansion (ECV) Performance Analytics

An end-to-end business intelligence, target-setting, and forecasting analytics pipeline designed to evaluate **Merchant Charge Volume (CV)** and **Expansion Charge Volume (ECV)**. Built with **PostgreSQL**, **Python**, and **Power BI**, this project translates raw multi-seller payment transactions into executive scorecards, cohort expansion tracking, variance driver diagnostics, and interactive "What-If" target simulations for financial and merchant performance analytics.

## ⚠️ Disclaimer

> **Educational & Practice Purpose Only:** This project was created strictly for educational, portfolio, and analytical skill-building purposes. All underlying transaction records come from the publicly available Kaggle *Brazilian E-Commerce Public Dataset by Olist*. Any references to Expansion Charge Volume (ECV) frameworks, merchant tiering, or target-setting methodologies are simulated business logic designed to practice enterprise financial and merchant analytics workflows and are not affiliated with, endorsed by, or representative of proprietary data from any financial institution or payment network.

## 📋 Table of Contents

1. [Business Context & Objectives](#-business-context--objectives)
2. [End-to-End Architecture](#-end-to-end-architecture)
3. [Repository Structure](#-repository-structure)
4. [KPI Definitions & Business Rules](#-kpi-definitions--business-rules)
5. [Data Dictionary](#-data-dictionary)
6. [Dashboard Overview](#-dashboard-overview)
7. [How to Reproduce This Project](#-how-to-reproduce-this-project)

## 🎯 Business Context & Objectives

In merchant acquiring, B2B payments, and financial performance management, sustainable revenue growth depends on two core engines: **acquiring and ramping new merchants** and **driving organic volume expansion among tenured merchants**.

This project addresses four core analytical pillars:

1. **Accurate Charge Volume Attribution:** Eliminating double-counting in multi-seller, multi-installment orders through proportional payment allocation in SQL.
2. **Expansion Charge Volume (ECV) Engineering:** Separating **New Merchant ECV** (first 6 months post-onboarding) from **Organic Expansion ECV** (incremental Month-over-Month growth from tenured merchants).
3. **Automated Target-Setting & Forecasting:** Using Python to segment merchants into tiers (`Enterprise`, `Mid-Market`, `SMB`), compute rolling run-rate targets, and generate a 4-month portfolio forecast with confidence intervals (`SARIMAX`).
4. **Executive Decision Support:** Delivering a 3-page Power BI scorecard featuring target attainment tracking, waterfall variance decomposition, regional performance mapping, and dynamic "What-If" scenario modeling.

## 🏗 End-to-End Architecture

```text
┌───────────────────────────┐
│   Kaggle Olist CSV Data   │  (Orders, Order Items, Payments, Sellers)
└─────────────┬─────────────┘
              │
              ▼
┌───────────────────────────┐
│   PostgreSQL (pgAdmin)    │  • Relational schema (01_schema_setup.sql)
│                           │  • Proportional payment allocation view
│                           │  • Cohort tenure & ECV engineering (02_ecv_kpi_views.sql)
└─────────────┬─────────────┘
              │
              ▼
┌───────────────────────────┐
│  Python Analytics Engine  │  • Merchant tier segmentation (Enterprise / Mid-Market / SMB)
│   (target_and_forecast.py)│  • Rolling 3-month run-rate target calculation & variance
│                           │  • SARIMAX 4-month portfolio charge volume forecast
└─────────────┬─────────────┘
              │
              ▼
┌───────────────────────────┐
│    Power BI Dashboard     │  • Star Schema data model (Dim_Date + Sellers + Fact tables)
│ (Merchant_ECV_Tracker.pbix)│  • Page 1: Executive Scorecard & Variance Waterfall
│                           │  • Page 2: Regional Filled Map & Merchant Drivers
│                           │  • Page 3: Time-Series Forecast & What-If Simulator
└───────────────────────────┘
```

## 📁 Repository Structure

```text
merchant-ecv-performance-analytics/
├── data/
│   ├── raw/                        # Raw Kaggle Olist CSVs (excluded via .gitignore)
│   └── processed/                  # Clean Python-exported tables for Power BI
│       ├── merchant_ecv_detailed.csv
│       ├── tier_performance_targets.csv
│       └── cv_forecast.csv
├── sql/
│   ├── 01_schema_setup.sql         # DDL table definitions for PostgreSQL
│   └── 02_ecv_kpi_views.sql        # Proportional allocation & ECV cohort SQL views
├── python/
│   ├── test_connection.py          # Database connectivity verification script
│   └── target_and_forecast.py      # Tiering, target-setting, variance & SARIMAX pipeline
├── powerbi/
│   └── Merchant_ECV_Tracker.pbix   # 3-page interactive Power BI report
├── screenshots/                    # Visual captures of the Power BI dashboard pages
├── .gitignore                      # Ignores data/raw/ large source files
└── README.md                       # Project documentation & data dictionary
```

## 📐 KPI Definitions & Business Rules

| Metric / Rule | Definition & Formula |
| :--- | :--- |
| **Valid Orders** | Excludes orders with `order_status IN ('canceled', 'unavailable')`. |
| **Allocated Charge Volume (`charge_volume`)** | $\left(\frac{\text{Seller Item Price} + \text{Freight}}{\text{Total Order Gross Value}}\right) \times \text{Total Order Payment Value}$ |
| **Onboarding Month (`onboarding_month`)** | The first calendar month (`DATE_TRUNC('month', order_purchase_timestamp)`) in which a merchant (`seller_id`) recorded a valid transaction. |
| **Merchant Tenure (`tenure_months`)** | Number of elapsed months between `onboarding_month` and the current `txn_month`. |
| **New Merchant ECV (`new_merchant_ecv`)** | $100\%$ of monthly Charge Volume generated by merchants in their first **6 months** (`tenure_months <= 5`). |
| **Organic Expansion ECV (`organic_expansion_ecv`)** | Positive Month-over-Month incremental volume ($\text{Monthly CV}_t - \text{Monthly CV}_{t-1} > 0$) generated by tenured merchants (`tenure_months > 5`). |
| **Total ECV (`total_ecv`)** | $\text{New Merchant ECV} + \text{Organic Expansion ECV}$ |
| **Merchant Tiering** | **Enterprise:** Top $10\%$ cumulative volume \| **Mid-Market:** $70\text{th}–90\text{th}$ percentile \| **SMB:** Bottom $70\%$. |
| **Monthly Target CV (`target_cv`)** | Prior 3-month rolling average Charge Volume multiplied by tier growth uplift (`SMB`: $+5\%$, `Mid-Market`: $+8\%$, `Enterprise`: $+12\%$). |
| **Target Attainment %** | $\frac{\text{Actual Charge Volume}}{\text{Target Charge Volume}}$ |

## 📖 Data Dictionary

### 1. `merchant_ecv_detailed.csv`

| Column | Type | Description |
| :--- | :--- | :--- |
| `seller_id` | String | Unique merchant identifier. |
| `merchant_state` | String | Two-letter state code where the merchant operates. |
| `onboarding_month` | Date | First active transaction month for the merchant. |
| `txn_month` | Date | Transaction reporting month (`YYYY-MM-01`). |
| `tenure_months` | Integer | Months elapsed since `onboarding_month`. |
| `monthly_cv` | Float | Total allocated Charge Volume for the merchant in `txn_month`. |
| `txn_count` | Integer | Distinct valid orders processed in `txn_month`. |
| `new_merchant_ecv` | Float | Expansion volume attributed to new merchant ramp (`tenure_months <= 5`). |
| `organic_expansion_ecv` | Float | Incremental MoM volume growth from tenured merchants (`tenure_months > 5`). |
| `total_ecv` | Float | Combined New Merchant ECV and Organic Expansion ECV. |
| `merchant_tier` | String | Volume-based merchant segment (`SMB`, `Mid-Market`, `Enterprise`). |

### 2. `tier_performance_targets.csv`

| Column | Type | Description |
| :--- | :--- | :--- |
| `txn_month` | Date | Transaction reporting month (`YYYY-MM-01`). |
| `merchant_tier` | String | Merchant segment (`SMB`, `Mid-Market`, `Enterprise`). |
| `monthly_cv` | Float | Actual Charge Volume for the tier. |
| `target_cv` | Float | Algorithmic target Charge Volume based on 3-month rolling run rate + tier uplift. |
| `target_ecv` | Float | Benchmark ECV goal ($35\%$ of `target_cv`). |
| `cv_variance` | Float | Dollar variance (`monthly_cv - target_cv`). |
| `attainment_pct` | Float | Ratio of Actual Charge Volume to Target Charge Volume. |

### 3. `cv_forecast.csv`

| Column | Type | Description |
| :--- | :--- | :--- |
| `txn_month` | Date | Forecasted future month (`YYYY-MM-01`). |
| `forecast_cv` | Float | Point forecast of portfolio Charge Volume generated by `SARIMAX(1,1,1)`. |
| `lower_ci` | Float | Lower $95\%$ confidence interval bound. |
| `upper_ci` | Float | Upper $95\%$ confidence interval bound. |

## 📊 Dashboard Overview

### Page 1: Executive Scorecard

* **KPI Summary Banner:** Tracks `Total Charge Volume`, `Total ECV`, `Target Attainment %`, and `Active Merchants`, paired with a dynamic KPI trend visual comparing actual volume against target.
* **Actual vs. Target Trend:** Line and clustered column chart tracking monthly volume execution against targets.
* **Variance Driver Waterfall:** Decomposes total dollar variance to target across `Enterprise`, `Mid-Market`, and `SMB` merchant tiers.

*(Add your screenshot path once uploaded: `![Executive Scorecard](screenshots/page1_executive_scorecard.png)`)*

### Page 2: Merchant & Regional Drivers

* **Geographic Concentration (Filled Map):** Shades states by `Total Charge Volume` using conditional gradient formatting to highlight regional volume hubs.
* **ECV Composition by Tier:** Stacked bar chart comparing `New Merchant ECV` vs. `Organic Expansion ECV` across merchant segments.
* **Top Merchant Leaderboard:** Granular merchant-level performance table showing state, tier, Charge Volume, and ECV contribution.

*(Add your screenshot path once uploaded: `![Merchant & Regional Drivers](screenshots/page2_merchant_regional_drivers.png)`)*

### Page 3: Forecast & "What-If" Target Simulator

* **4-Month Portfolio Forecast:** Plots `SARIMAX` point forecasts (`forecast_cv`) alongside `lower_ci` and `upper_ci` risk bands.
* **Interactive What-If Scenario Planning:** Uses a Power BI Numeric Range parameter (`Growth Uplift %` from `-10%` to `+25%`) wired into a `Simulated ECV` DAX measure so stakeholders can model upside and downside ECV scenarios in real time.

*(Add your screenshot path once uploaded: `![Forecast & Simulator](screenshots/page3_forecast_simulator.png)`)*

## 🚀 How to Reproduce This Project

### Prerequisites

* **PostgreSQL 14+** & **pgAdmin 4**
* **Python 3.9+** with `pandas`, `numpy`, `sqlalchemy`, `psycopg2-binary`, and `statsmodels`
* **Microsoft Power BI Desktop**

### Step-by-Step Setup

1. **Download the Dataset:**
   * Download the **Brazilian E-Commerce Public Dataset by Olist** from Kaggle and place `olist_orders_dataset.csv`, `olist_order_items_dataset.csv`, `olist_order_payments_dataset.csv`, and `olist_sellers_dataset.csv` into `data/raw/`.

2. **Initialize PostgreSQL Database & Views:**
   * Create a local database (e.g., `merchant_ecv_db`) in pgAdmin.
   * Execute `sql/01_schema_setup.sql` and import the 4 CSV files into their respective tables.
   * Execute `sql/02_ecv_kpi_views.sql` to create `vw_merchant_order_volume` and `vw_monthly_merchant_ecv`.

3. **Run the Python Target & Forecasting Pipeline:**
   ```bash
   pip install pandas numpy sqlalchemy psycopg2-binary statsmodels
   # Update DB_PASS and DB_NAME in python/target_and_forecast.py
   python python/target_and_forecast.py
   ```

4. **Explore the Power BI Report:**
   * Open `powerbi/Merchant_ECV_Tracker.pbix` in Power BI Desktop and click **Refresh** to load the latest files from `data/processed/`.
