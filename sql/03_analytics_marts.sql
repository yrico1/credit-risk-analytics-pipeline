-- Risk and volume share by LendingClub grade (uses window SUM OVER for % of total)
CREATE OR REPLACE VIEW vw_risk_by_grade AS 
SELECT 
    grade,
    COUNT(*) AS total_loans, 
    SUM(funded_amnt) AS total_funded,
    ROUND(AVG(int_rate), 2) AS avg_int_rate,
    ROUND(AVG(is_default) * 100, 2) AS default_rate_pct,
    ROUND(SUM(funded_amnt) * 100.0 / SUM(SUM(funded_amnt)) OVER(), 2) AS pct_of_volume
FROM clean_loans
GROUP BY grade;

-- Yearly loan volume and default rate with YoY change (CTE + LAG window function)
CREATE OR REPLACE VIEW vw_vintage_trends AS 
WITH yearly AS (
    SELECT
        EXTRACT(YEAR FROM issue_d)::INT AS issue_year,
        COUNT(*) AS total_loans,
        SUM(funded_amnt) AS total_funded,
        ROUND(AVG(is_default) * 100, 2) AS default_rate_pct
    FROM clean_loans
    GROUP BY issue_year
)
SELECT
    *,
    ROUND(default_rate_pct - LAG(default_rate_pct) OVER (ORDER BY issue_year), 2) AS
yoy_change_pct
FROM yearly 
ORDER BY issue_year;

-- State-level risk ranked highest to lowest default rate (RANK window function)
CREATE OR REPLACE VIEW vw_state_risk AS
SELECT
    addr_state,
    COUNT(*) AS total_loans,
    SUM(funded_amnt) AS total_funded,
    ROUND(AVG(fico_range_high), 2) AS avg_fico_high,
    ROUND(AVG(fico_range_low), 2) AS avg_fico_low,
    ROUND(AVG(is_default) * 100, 2) AS default_rate_pct,
    RANK() OVER (ORDER BY AVG(is_default) DESC) AS risk_rank
FROM clean_loans
GROUP BY addr_state
ORDER BY risk_rank;

-- Loan purpose risk breakdown ranked by default rate
CREATE OR REPLACE VIEW vw_purpose_summary AS
SELECT
    purpose, 
    COUNT(*) AS total_loans,
    SUM(funded_amnt) AS total_funded,
    ROUND(AVG(fico_range_high), 2) AS avg_fico_high,
    ROUND(AVG(fico_range_low), 2) AS avg_fico_low,
    ROUND(AVG(is_default) * 100, 2) AS default_rate_pct,
    RANK() OVER (ORDER BY AVG(is_default) DESC) AS purpose_rank
FROM clean_loans
GROUP BY purpose
