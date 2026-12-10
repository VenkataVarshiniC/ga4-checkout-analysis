-- Product.ai portfolio study: starter queries
-- Dataset: bigquery-public-data.ga4_obfuscated_sample_ecommerce (Google Merchandise Store, 2020-11-01 to 2021-01-31)
-- Run each query separately in the BigQuery console (free Sandbox works). Export each result as CSV.

-- ============================================================
-- Q1. DATA CHECK: what events exist, and how much is there?
-- ============================================================
SELECT
  event_name,
  COUNT(*) AS events,
  COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY event_name
ORDER BY events DESC;

-- ============================================================
-- Q2. DATA CHECK: is the coupon field usable on purchases?
-- Placeholders like '(not set)', '<Other>' and '' count as missing.
-- ============================================================
SELECT
  CASE
    WHEN i.coupon IS NULL OR i.coupon IN ('', '(not set)', '<Other>') THEN 'no / unknown coupon'
    ELSE 'coupon used'
  END AS coupon_status,
  COUNT(*) AS purchased_items,
  COUNT(DISTINCT e.ecommerce.transaction_id) AS transactions
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` AS e,
  UNNEST(e.items) AS i
WHERE e.event_name = 'purchase'
GROUP BY coupon_status;

-- ============================================================
-- Q3. FUNNEL: where do shoppers drop off, by device?
-- Counts unique users who reached each step at least once.
-- ============================================================
SELECT
  device.category AS device,
  COUNT(DISTINCT IF(event_name = 'session_start',  user_pseudo_id, NULL)) AS visited,
  COUNT(DISTINCT IF(event_name = 'view_item',      user_pseudo_id, NULL)) AS viewed_item,
  COUNT(DISTINCT IF(event_name = 'add_to_cart',    user_pseudo_id, NULL)) AS added_to_cart,
  COUNT(DISTINCT IF(event_name = 'begin_checkout', user_pseudo_id, NULL)) AS began_checkout,
  COUNT(DISTINCT IF(event_name = 'purchase',       user_pseudo_id, NULL)) AS purchased
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY device
ORDER BY visited DESC;

-- ============================================================
-- Q4. ORDER VALUE: do coupon orders differ from non-coupon orders?
-- One row per transaction to avoid join fanout from the items array.
-- ============================================================
WITH orders AS (
  SELECT
    e.ecommerce.transaction_id AS transaction_id,
    ANY_VALUE(e.ecommerce.purchase_revenue) AS revenue,
    LOGICAL_OR(i.coupon IS NOT NULL AND i.coupon NOT IN ('', '(not set)', '<Other>')) AS used_coupon
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*` AS e,
    UNNEST(e.items) AS i
  WHERE e.event_name = 'purchase'
    AND e.ecommerce.transaction_id IS NOT NULL
    AND e.ecommerce.transaction_id NOT IN ('', '(not set)')
  GROUP BY transaction_id
)
SELECT
  used_coupon,
  COUNT(*) AS orders,
  ROUND(AVG(revenue), 2) AS avg_order_value,
  ROUND(APPROX_QUANTILES(revenue, 2)[OFFSET(1)], 2) AS median_order_value
FROM orders
GROUP BY used_coupon;
