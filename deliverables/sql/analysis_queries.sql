-- FlowTrack FP&A analysis queries

-- 1) MRR trend by segment
SELECT
  DATE_TRUNC('month', s.start_date) AS month,
  c.segment,
  SUM(s.monthly_recurring_revenue) AS mrr
FROM fact_subscriptions s
JOIN dim_customers c ON s.customer_id = c.customer_id
WHERE s.is_active = TRUE
GROUP BY 1, 2
ORDER BY 1, 2;

-- 2) Churn rate by month
WITH churned AS (
  SELECT DATE_TRUNC('month', end_date) AS month, COUNT(*) AS churned_customers
  FROM fact_subscriptions
  WHERE end_date IS NOT NULL AND end_date <> ''
  GROUP BY 1
),
active AS (
  SELECT DATE_TRUNC('month', start_date) AS month, COUNT(DISTINCT customer_id) AS active_customers
  FROM fact_subscriptions
  WHERE is_active = TRUE
  GROUP BY 1
)
SELECT
  a.month,
  churned_customers,
  active_customers,
  churned_customers::DECIMAL / NULLIF(active_customers, 0) AS churn_rate
FROM active a
LEFT JOIN churned c ON a.month = c.month
ORDER BY 1;

-- 3) CAC proxy (S&M spend / new customers)
WITH new_customers AS (
  SELECT DATE_TRUNC('month', start_date) AS month, COUNT(DISTINCT customer_id) AS new_customers
  FROM fact_subscriptions
  GROUP BY 1
),
sm_spend AS (
  SELECT month, SUM(amount) AS sm_spend
  FROM fact_expenses
  WHERE department = 'Sales & Marketing'
  GROUP BY 1
)
SELECT
  n.month,
  sm_spend,
  new_customers,
  sm_spend / NULLIF(new_customers, 0) AS cac_proxy
FROM new_customers n
LEFT JOIN sm_spend s ON n.month = s.month
ORDER BY 1;

-- 4) Pipeline conversion rate
SELECT
  segment,
  COUNT(*) FILTER (WHERE stage = 'Closed Won')::DECIMAL / NULLIF(COUNT(*), 0) AS win_rate
FROM fact_sales_pipeline
GROUP BY 1
ORDER BY 1;

-- 5) NRR (simple proxy)
WITH mrr_start AS (
  SELECT customer_id, month, SUM(mrr_start) AS mrr_start
  FROM (
    SELECT customer_id, DATE_TRUNC('month', start_date) AS month, monthly_recurring_revenue AS mrr_start
    FROM fact_subscriptions
  ) t
  GROUP BY 1, 2
),
  mrr_end AS (
  SELECT customer_id, month, SUM(mrr_end) AS mrr_end
  FROM (
    SELECT customer_id, DATE_TRUNC('month', start_date) AS month, monthly_recurring_revenue AS mrr_end
    FROM fact_subscriptions
  ) t
  GROUP BY 1, 2
)
SELECT
  s.month,
  SUM(e.mrr_end) / NULLIF(SUM(s.mrr_start), 0) AS nrr
FROM mrr_start s
JOIN mrr_end e ON s.customer_id = e.customer_id AND s.month = e.month
GROUP BY 1
ORDER BY 1;

-- 6) Budget vs Actual variance
SELECT
  a.month,
  a.revenue AS actual_revenue,
  b.revenue AS budget_revenue,
  a.revenue - b.revenue AS revenue_variance,
  a.opex - b.opex AS opex_variance,
  a.operating_income - b.operating_income AS op_income_variance
FROM fact_actuals a
JOIN fact_budget b ON a.month = b.month
ORDER BY 1;
