from pathlib import Path
import altair as alt
import pandas as pd
import streamlit as st

st.set_page_config(page_title="Credit Risk Dashboard", layout="wide")
st.title("Loan Default & Credit Risk Analytics")
st.caption("LendingClub 2007–2018 completed loans (Fully Paid vs. Charged Off / Default)")

# Load pre-aggregated SQL view outputs so the app runs fast without a live DB connection
DATA_DIR = Path(__file__).resolve().parent.parent / "data" / "processed"
grade_df = pd.read_csv(DATA_DIR / "risk_by_grade.csv")
trends_df = pd.read_csv(DATA_DIR / "vintage_trends.csv")
state_df = pd.read_csv(DATA_DIR / "state_risk.csv")
purpose_df = pd.read_csv(DATA_DIR / "purpose_summary.csv")

# Out-of-time test metrics (trained on <= 2015, eval on 2016-2017)
model_df = pd.DataFrame([
    {
        "Model": "Logistic Regression",
        "ROC-AUC": 0.7056,
        "KS": 0.2991,
        "Precision": 0.3661,
        "Recall": 0.6146,
    },
    {
        "Model": "XGBoost",
        "ROC-AUC": 0.7132,
        "KS": 0.3081,
        "Precision": 0.3706,
        "Recall": 0.6276,
    },
])

# Sidebar filter prevents tiny-sample states (e.g., IA with 7 loans) from skewing risk rankings
st.sidebar.header("Filters")
min_loans = st.sidebar.slider("Min loans per state", 0, 50000, 1000, step=500)
filtered_states = state_df[state_df["total_loans"] >= min_loans].head(10)

# Top KPI row
total_loans = int(grade_df["total_loans"].sum())
total_funded = grade_df["total_funded"].sum()
c1, c2, c3, c4 = st.columns(4)
c1.metric("Total Loans", f"{total_loans:,}")
c2.metric("Total Funded", f"${total_funded / 1e9:.2f}B")
c3.metric("Overall Default Rate", "19.96%")
c4.metric("Best Model ROC-AUC", "0.7132")

# Row 1: Grade risk + Vintage trends
left, right = st.columns(2)

with left:
    st.subheader("Default Rate by LendingClub Grade")
    grade_chart = (
        alt.Chart(grade_df)
        .mark_bar(color="steelblue")
        .encode(
            x=alt.X("grade:N", title="Grade", axis=alt.Axis(labelAngle=0)),
            y=alt.Y("default_rate_pct:Q", title="Default Rate (%)"),
            tooltip=["grade", "total_loans", "default_rate_pct", "avg_int_rate", "pct_of_volume"],
        )
    )
    st.altair_chart(grade_chart, width="stretch")

with right:
    st.subheader("Default Rate by Issue Year (Vintage Trends)")
    vintage_chart = (
        alt.Chart(trends_df)
        .mark_line(point=True, color="steelblue")
        .encode(
            x=alt.X("issue_year:O", title="Issue Year", axis=alt.Axis(labelAngle=0)),
            y=alt.Y("default_rate_pct:Q", title="Default Rate (%)"),
            tooltip=["issue_year", "total_loans", "default_rate_pct", "yoy_change_pct"],
        )
    )
    st.altair_chart(vintage_chart, width="stretch")
    st.caption(
        "Note: 2018 appears artificially low because the dataset ends in Dec 2018, "
        "so only fast payoffs and early defaults had closed (vintage bias)."
    )

# Row 2: State risk + Loan purpose
left2, right2 = st.columns(2)

with left2:
    st.subheader(f"Top 10 Riskiest States (≥ {min_loans:,} loans)")
    state_chart = (
        alt.Chart(filtered_states)
        .mark_bar(color="steelblue")
        .encode(
            x=alt.X("addr_state:N", title="State", sort="-y", axis=alt.Axis(labelAngle=0)),
            y=alt.Y("default_rate_pct:Q", title="Default Rate (%)"),
            tooltip=["addr_state", "total_loans", "default_rate_pct", "avg_fico_low"],
        )
    )
    st.altair_chart(state_chart, width="stretch")

with right2:
    st.subheader("Default Rate by Loan Purpose")
    purpose_chart = (
        alt.Chart(purpose_df)
        .mark_bar(color="steelblue")
        .encode(
            y=alt.Y("purpose:N", title="Purpose", sort="-x"),
            x=alt.X("default_rate_pct:Q", title="Default Rate (%)"),
            tooltip=["purpose", "total_loans", "default_rate_pct", "avg_fico_low"],
        )
    )
    st.altair_chart(purpose_chart, width="stretch")

# Model evaluation summary
st.subheader("Model Performance Comparison (2016–2017 Out-of-Time Test Set)")
st.dataframe(model_df, hide_index=True, width="stretch")
