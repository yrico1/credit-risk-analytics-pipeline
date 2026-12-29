from pathlib import Path
import pandas as pd
import streamlit as st
import altair as alt

st.set_page_config(page_title="Credit Risk Dashboard", layout="wide")
st.title("Loan Default & Credit Risk Analytics")

# Load the exported SQL and CSVs
DATA_DIR = Path(__file__).resolve().parent.parent / "data" / "processed"
grade_df = pd.read_csv(DATA_DIR / "risk_by_grade.csv")

# Top KPI row
c1, c2, c3, c4 = st.columns(4)
c1.metric("Total Loans", f"{grade_df["total_loans"].sum():,}")
c2.metric("Total Funded", f"${grade_df["total_funded"].sum() / 1e9:.2f}B")
c3.metric("Average Default Rate", "19.96%")
c4.metric("Best Model ROC-AUC", "0.7132")

chart = (
    alt.Chart(grade_df)
    .mark_bar(color="steelblue")
    .encode(
        x=alt.X("grade:N", title="Grade", axis=alt.Axis(labelAngle=0)),
        y=alt.Y("default_rate_pct:Q", title="Default Rate (%)"),
        tooltip=["grade", "total_loans", "default_rate_pct", "avg_int_rate"],
    )
)
st.altair_chart(chart, width="stretch")

