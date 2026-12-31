-- Build clean modeling & reporting table from completed loans only.
-- In-progress loans (Current/Late/Grace) are excluded to avoid right-censoring bias.
-- Post-loan columns (recoveries, total_pymnt, hardship_*, settlement_*) are omitted to prevent leakage.
DROP TABLE IF EXISTS clean_loans;
CREATE TABLE clean_loans AS 
SELECT 
    id,
    NULLIF(annual_inc, '')::NUMERIC AS annual_inc, 
    NULLIF(funded_amnt, '')::NUMERIC AS funded_amnt,
    grade, 
    home_ownership, 
    verification_status, 
    NULLIF(installment, '')::NUMERIC AS installment, 
    purpose, 
    NULLIF(delinq_2yrs, '')::NUMERIC::INT AS  delinq_2yrs,
    addr_state, 
    NULLIF(dti, '')::NUMERIC AS dti, 
    NULLIF(pub_rec, '')::NUMERIC::INT AS pub_rec,
    NULLIF(inq_last_6mths, '')::NUMERIC::INT AS inq_last_6mths, 
    NULLIF(open_acc, '')::NUMERIC::INT AS open_acc,
    initial_list_status, 
    NULLIF(fico_range_high, '')::NUMERIC::INT AS fico_range_high, 
    application_type, 
    NULLIF(all_util, '')::NUMERIC::INT AS all_util,
    NULLIF(total_rev_hi_lim, '')::NUMERIC::INT AS total_rev_hi_lim, 
    NULLIF(avg_cur_bal, '')::NUMERIC::INT AS avg_cur_bal,
    NULLIF(loan_amnt, '')::NUMERIC AS loan_amnt,
    disbursement_method, 
    CASE TRIM(emp_length)
        WHEN '< 1 year' THEN 0
        WHEN '1 year' THEN 1
        WHEN '2 years' THEN 2
        WHEN '3 years' THEN 3
        WHEN '4 years' THEN 4
        WHEN '5 years' THEN 5
        WHEN '6 years' THEN 6
        WHEN '7 years' THEN 7
        WHEN '8 years' THEN 8
        WHEN '9 years' THEN 9
        WHEN '10+ years' THEN 10
        ELSE NULL
    END AS emp_length,
    REPLACE(TRIM(term), ' months', '')::INT AS term,
    NULLIF(int_rate, '')::NUMERIC AS int_rate, 
    sub_grade, 
    TO_DATE(NULLIF(issue_d, ''), 'Mon-YYYY') AS issue_d,
    NULLIF(fico_range_low, '')::NUMERIC::INT AS fico_range_low,
    NULLIF(revol_bal, '')::NUMERIC::INT AS revol_bal, 
    NULLIF(revol_util, '')::NUMERIC AS revol_util, 
    NULLIF(pub_rec_bankruptcies, '')::NUMERIC::INT AS pub_rec_bankruptcies,
    loan_status,
    CASE   
        WHEN loan_status IN ('Charged Off', 'Default') THEN 1
        ELSE 0
    END AS is_default
FROM raw_accepted_loans 
WHERE loan_status IN ('Fully Paid', 'Charged Off', 'Default');

-- Data-quality checks: row count/default rate, duplicates, NULLs, and min/max outliers
SELECT COUNT(*) AS total_rows, ROUND(AVG(is_default) * 100, 2) AS default_pct FROM
clean_loans;
SELECT COUNT(*) - COUNT(DISTINCT id) AS duplicate_ids FROM clean_loans;
SELECT 
    COUNT(*) FILTER (WHERE id is NULL) AS id_nulls,
    COUNT(*) FILTER (WHERE loan_amnt is NULL) AS loan_amnt_nulls,
    COUNT(*) FILTER (WHERE int_rate is NULL) AS int_rate_nulls,
    COUNT(*) FILTER (WHERE issue_d is NULL) AS issue_d_nulls,
    COUNT(*) FILTER (WHERE dti is NULL) AS dti_nulls,
    COUNT(*) FILTER (WHERE emp_length is NULL) AS emp_length_nulls,
    COUNT(*) FILTER (WHERE revol_util is NULL) AS revol_util_nulls,
    COUNT(*) FILTER (WHERE all_util is NULL) AS all_util_nulls,
    COUNT(*) FILTER (WHERE total_rev_hi_lim is NULL) AS total_rev_hi_lim_nulls,
    COUNT(*) FILTER (WHERE avg_cur_bal is NULL) AS avg_cur_bal_nulls,
    COUNT(*) FILTER (WHERE pub_rec_bankruptcies is NULL) AS pub_rec_bankruptcies_nulls
FROM clean_loans;
SELECT 
    MIN(loan_amnt),
    MAX(loan_amnt),
    MIN(funded_amnt),
    MAX(funded_amnt),
    MIN(installment),
    MAX(installment),
    MIN(int_rate),
    MAX(int_rate),
    MIN(fico_range_high),
    MAX(fico_range_high),
    MIN(fico_range_low),
    MAX(fico_range_low),
    MIN(issue_d),
    MAX(issue_d),
    MIN(annual_inc), 
    MAX(annual_inc), 
    MIN(dti), 
    MAX(dti), 
    MIN(revol_util),
    MAX(revol_util)
FROM clean_loans;
