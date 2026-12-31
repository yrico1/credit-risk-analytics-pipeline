# Loan Default & Credit Risk Analytics Pipeline

An end-to-end credit risk analytics project built on **2.26M+ LendingClub loans (2007–2018)** covering **analytics engineering (PostgreSQL)**, **risk modeling (Python / scikit-learn / XGBoost)**, and **interactive reporting (Streamlit)**.

## Architecture

```text
Raw Kaggle CSV (2.26M rows, 151 cols)
        │
        ▼
PostgreSQL: raw_accepted_loans (all TEXT staging table)
        │  sql/01_schema.sql
        ▼
PostgreSQL: clean_loans (1.35M completed loans, 33 typed cols + DQ checks)
        │  sql/02_cleaning.sql
        ▼
SQL Analytics Marts (4 views using CTEs & window functions)
        │  sql/03_analytics_marts.sql  ──►  data/processed/*.csv
        ▼
Python EDA & Risk Modeling  ◄───────  notebooks/01_eda_and_modeling.ipynb
  (Time-based split, Logistic Regression baseline vs. XGBoost)
        │
        ▼
Streamlit Dashboard  ───────────────  dashboard/app.py
```

## Dashboard Preview

<!-- Replace these paths after saving your screenshots in images/ -->
![Streamlit Dashboard Overview](images/dashboard_overview.png)

<p float="left">
  <img src="images/roc_curve.png" width="48%" alt="ROC Curve Comparison" />
  <img src="images/feature_importance.png" width="48%" alt="XGBoost Top 15 Features" />
</p>

## Key Business & Risk Insights

- **Risk pricing tracks default rate linearly:** Default rate climbs from **6.04% (Grade A)** to **49.93% (Grade G)** — an **8.3× jump** — while average interest rate rises from 7.11% to 27.73%. Grades **B + C** drive **54.7% of funded volume** (~$10.6B of ~$19.4B).
- **2018 vintage bias (right-censoring):** Default rates rose from **15.60% (2013)** to a peak of **23.29% (2016)**. The apparent drop to **15.76% (-7.37 pp)** in 2018 is an artifact of the dataset ending in Dec 2018—only fast payoffs and early defaults had closed.
- **Purpose risk goes beyond credit score:** `small_business` loans default at **29.71%** despite having higher average FICO scores (~704–708) than `debt_consolidation` (~694–698, 21.15% default) and `credit_card` (~695–699, 16.93% default).
- **Geographic spread (~2×):** Among high-volume states, `MS` (**26.08%**), `NE` (**25.18%**), and `AR` (**24.09%**) default nearly twice as often as `DC` (**13.21%**), `ME` (**13.84%**), and `VT` (**13.95%**). `NY` ($1.57B, **22.05%**) and `FL` ($1.31B, **21.48%**) stand out as both high-volume and above-average risk.

## Data-Quality Findings & Modeling Decisions

| Issue Caught | Impact / Action |
| :--- | :--- |
| **33 `NULL` `loan_status` rows** | Footer/blank rows in raw CSV; excluded when filtering to completed loans |
| **878K+ in-progress loans** | `Current` / `Late` / `Grace` dropped for modeling to avoid right-censoring bias |
| **Post-loan leakage columns** | Dropped `total_pymnt`, `recoveries`, `hardship_*`, `debt_settlement_*`, `loan_status` |
| **`all_util` ~60% `NULL`** | 807,767 of 1,345,350 rows missing (tracked starting late 2015); dropped from modeling |
| **`dti` sentinel values** | Found `dti = -1.0` and `999.0` (535 invalid rows `< 0` or `> 100`); converted to `NaN` |
| **Extreme outliers** | `revol_util` maxed at `892.3%` (clipped to `100%`); `annual_inc` `0`→`NaN` and capped at 99th percentile |
| **Iowa (`IA`) sample size** | Only 7 loans in dataset; dashboard includes a sidebar slider (default ≥ 1,000 loans) |

## Model Performance (Out-of-Time Test Set)

Models were trained on origination-time features only using a **time-based split** to reflect real-world deployment and avoid 2018 vintage bias:
- **Train (`≤ 2015`):** 826,606 loans (`18.43%` default rate)
- **Test (`2016–2017`):** 462,426 loans (`23.23%` default rate — real distribution shift)

Imputation, scaling, and one-hot encoding were fit **inside scikit-learn `Pipeline`s** to prevent train/test leakage.

| Model | ROC-AUC | KS Statistic | Precision | Recall |
| :--- | :---: | :---: | :---: | :---: |
| Logistic Regression (balanced) | 0.7056 | 0.2991 | 0.3661 | 0.6146 |
| **XGBoost** (`scale_pos_weight`) | **0.7132** | **0.3081** | **0.3706** | **0.6276** |

## Project Structure

```text
credit-risk-analytics-pipeline/
├── data/
│   ├── raw/                        # Raw LendingClub CSVs (gitignored)
│   └── processed/                  # Exported SQL view CSVs for Streamlit
├── sql/
│   ├── 01_schema.sql               # Staging table definition (151 TEXT cols)
│   ├── 02_cleaning.sql             # Type casting, target flag, DQ checks
│   └── 03_analytics_marts.sql      # Reporting views (CTEs & window functions)
├── notebooks/
│   └── 01_eda_and_modeling.ipynb   # EDA, feature engineering, LR + XGBoost
├── dashboard/
│   └── app.py                      # Interactive Streamlit dashboard
├── images/                         # Screenshots & exported plots for README
└── README.md
```

## How to Run Locally

1. **Database setup (PostgreSQL):**
   ```bash
   createdb credit_risk
   psql credit_risk -f sql/01_schema.sql
   psql credit_risk -c "\copy raw_accepted_loans FROM 'data/raw/accepted_2007_to_2018Q4.csv' WITH (FORMAT csv, HEADER true);"
   psql credit_risk -f sql/02_cleaning.sql
   psql credit_risk -f sql/03_analytics_marts.sql
   ```
2. **Launch the Streamlit dashboard** *(works immediately using `data/processed/*.csv`—no Postgres required)*:
   ```bash
   pip install streamlit pandas altair
   streamlit run dashboard/app.py
   ```
3. **Explore the modeling notebook:**
   Open `notebooks/01_eda_and_modeling.ipynb` after installing `sqlalchemy`, `psycopg2-binary`, `scikit-learn`, `xgboost`, and `matplotlib`.

## Data Source
- [LendingClub Loan Data (2007–2018Q4) on Kaggle](https://www.kaggle.com/datasets/wordsforthewise/lending-club)
