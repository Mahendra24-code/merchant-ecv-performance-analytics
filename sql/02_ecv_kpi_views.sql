-- ============================================================================
-- FILE: sql/02_ecv_kpi_views.sql
-- PURPOSE: Calculate Charge Volume and Expansion Charge Volume (ECV)
-- ============================================================================

-- VIEW 1: Fairly split payment dollars per merchant on every valid order
CREATE OR REPLACE VIEW vw_merchant_order_volume AS
WITH order_item_totals AS (
    -- Step A: How much did each merchant sell inside each order?
    SELECT 
        order_id,
        seller_id,
        SUM(price + freight_value) AS seller_order_gross
    FROM olist_order_items
    GROUP BY order_id, seller_id
),
order_gross AS (
    -- Step B: What was the grand total of all items in that order?
    SELECT 
        order_id,
        SUM(seller_order_gross) AS total_order_gross
    FROM order_item_totals
    GROUP BY order_id
),
order_payments_agg AS (
    -- Step C: How much did the customer actually pay across all payment rows?
    SELECT 
        order_id,
        SUM(payment_value) AS total_payment_value
    FROM olist_order_payments
    GROUP BY order_id
)
-- Step D: Join everything together and compute each merchant's fair payment share
SELECT 
    o.order_id,
    oit.seller_id,
    s.seller_state AS merchant_state,
    s.seller_city AS merchant_city,
    DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS txn_month,
    o.order_purchase_timestamp::DATE AS txn_date,
    ROUND(
        (oit.seller_order_gross / NULLIF(og.total_order_gross, 0)) * op.total_payment_value, 
        2
    ) AS charge_volume
FROM olist_orders o
JOIN order_item_totals oit ON o.order_id = oit.order_id
JOIN order_gross og ON o.order_id = og.order_id
JOIN order_payments_agg op ON o.order_id = op.order_id
JOIN olist_sellers s ON oit.seller_id = s.seller_id
WHERE o.order_status NOT IN ('canceled', 'unavailable');


-- VIEW 2: Monthly Merchant Scorecard with New ECV & Organic Expansion ECV
CREATE OR REPLACE VIEW vw_monthly_merchant_ecv AS
WITH merchant_monthly AS (
    -- Step A: Sum total dollars and order counts per merchant per month
    SELECT 
        seller_id,
        merchant_state,
        txn_month,
        SUM(charge_volume) AS monthly_cv,
        COUNT(DISTINCT order_id) AS txn_count
    FROM vw_merchant_order_volume
    GROUP BY seller_id, merchant_state, txn_month
),
merchant_cohorts AS (
    -- Step B: Find each merchant's first month and previous month sales
    SELECT 
        seller_id,
        merchant_state,
        txn_month,
        monthly_cv,
        txn_count,
        MIN(txn_month) OVER (PARTITION BY seller_id) AS onboarding_month,
        LAG(monthly_cv, 1, 0) OVER (PARTITION BY seller_id ORDER BY txn_month) AS prev_month_cv
    FROM merchant_monthly
)
-- Step C: Apply ECV business rules
SELECT 
    seller_id,
    merchant_state,
    onboarding_month,
    txn_month,
    -- Calculate age of merchant in months
    (EXTRACT(YEAR FROM AGE(txn_month, onboarding_month)) * 12 + 
     EXTRACT(MONTH FROM AGE(txn_month, onboarding_month)))::INT AS tenure_months,
    monthly_cv,
    txn_count,
    -- Rule 1: New Merchant ECV (First 6 months: tenure 0 to 5)
    CASE 
        WHEN (EXTRACT(YEAR FROM AGE(txn_month, onboarding_month)) * 12 + 
              EXTRACT(MONTH FROM AGE(txn_month, onboarding_month))) <= 5 
        THEN monthly_cv 
        ELSE 0 
    END AS new_merchant_ecv,
    -- Rule 2: Organic Expansion ECV (Tenure >= 6 months AND sales beat last month)
    CASE 
        WHEN (EXTRACT(YEAR FROM AGE(txn_month, onboarding_month)) * 12 + 
              EXTRACT(MONTH FROM AGE(txn_month, onboarding_month))) > 5 
             AND monthly_cv > prev_month_cv 
        THEN (monthly_cv - prev_month_cv) 
        ELSE 0 
    END AS organic_expansion_ecv
FROM merchant_cohorts;