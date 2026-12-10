-- Product.ai portfolio study, part 2: "Why do shoppers quit after shipping?"
-- Dataset: bigquery-public-data.ga4_obfuscated_sample_ecommerce (2020-11-01 to 2021-01-31)
-- Coupon field was empty on all 4,452 transactions (q2_coupons.csv), so the study now focuses on checkout drop-off.
-- Run each query separately and download each result as CSV.

-- ============================================================
-- Q5. FULL FUNNEL BY DEVICE (replaces Q3)
-- Unique users reaching each step. Is the shipping -> payment drop worse on mobile?
-- ============================================================
SELECT
  device.category AS device,
  COUNT(DISTINCT IF(event_name = 'session_start',     user_pseudo_id, NULL)) AS visited,
  COUNT(DISTINCT IF(event_name = 'view_item',         user_pseudo_id, NULL)) AS viewed_item,
  COUNT(DISTINCT IF(event_name = 'add_to_cart',       user_pseudo_id, NULL)) AS added_to_cart,
  COUNT(DISTINCT IF(event_name = 'begin_checkout',    user_pseudo_id, NULL)) AS began_checkout,
  COUNT(DISTINCT IF(event_name = 'add_shipping_info', user_pseudo_id, NULL)) AS added_shipping,
  COUNT(DISTINCT IF(event_name = 'add_payment_info',  user_pseudo_id, NULL)) AS added_payment,
  COUNT(DISTINCT IF(event_name = 'purchase',          user_pseudo_id, NULL)) AS purchased
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY device
ORDER BY visited DESC;

-- ============================================================
-- Q6. DROP-OFF OVER TIME (by week)
-- Hypothesis: holiday shipping deadlines in December make people quit at the shipping step.
-- ============================================================
SELECT
  DATE_TRUNC(PARSE_DATE('%Y%m%d', event_date), WEEK(MONDAY)) AS week_start,
  COUNT(DISTINCT IF(event_name = 'begin_checkout',    user_pseudo_id, NULL)) AS began_checkout,
  COUNT(DISTINCT IF(event_name = 'add_shipping_info', user_pseudo_id, NULL)) AS added_shipping,
  COUNT(DISTINCT IF(event_name = 'add_payment_info',  user_pseudo_id, NULL)) AS added_payment,
  COUNT(DISTINCT IF(event_name = 'purchase',          user_pseudo_id, NULL)) AS purchased
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY week_start
ORDER BY week_start;

-- ============================================================
-- Q7. DROP-OFF BY COUNTRY (top 15 by checkouts)
-- Hypothesis: international shoppers quit after seeing shipping options/costs.
-- ============================================================
SELECT
  geo.country AS country,
  COUNT(DISTINCT IF(event_name = 'begin_checkout',    user_pseudo_id, NULL)) AS began_checkout,
  COUNT(DISTINCT IF(event_name = 'add_shipping_info', user_pseudo_id, NULL)) AS added_shipping,
  COUNT(DISTINCT IF(event_name = 'add_payment_info',  user_pseudo_id, NULL)) AS added_payment,
  COUNT(DISTINCT IF(event_name = 'purchase',          user_pseudo_id, NULL)) AS purchased
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY country
ORDER BY began_checkout DESC
LIMIT 15;

-- ============================================================
-- Q8. DROP-OFF BY TRAFFIC SOURCE
-- Do shoppers from some channels (ads, email, organic) quit more at shipping?
-- ============================================================
SELECT
  traffic_source.medium AS medium,
  COUNT(DISTINCT IF(event_name = 'begin_checkout',    user_pseudo_id, NULL)) AS began_checkout,
  COUNT(DISTINCT IF(event_name = 'add_shipping_info', user_pseudo_id, NULL)) AS added_shipping,
  COUNT(DISTINCT IF(event_name = 'add_payment_info',  user_pseudo_id, NULL)) AS added_payment,
  COUNT(DISTINCT IF(event_name = 'purchase',          user_pseudo_id, NULL)) AS purchased
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY medium
ORDER BY began_checkout DESC;

-- ============================================================
-- Q9. CART SIZE: do bigger or smaller carts quit after shipping?
-- One row per user: their largest cart value at the shipping step, and whether they reached payment.
-- ============================================================
WITH shipping AS (
  SELECT
    user_pseudo_id,
    MAX((SELECT SUM(i.price * i.quantity) FROM UNNEST(items) AS i)) AS cart_value
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name = 'add_shipping_info'
  GROUP BY user_pseudo_id
),
payment AS (
  SELECT DISTINCT user_pseudo_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name = 'add_payment_info'
)
SELECT
  CASE
    WHEN s.cart_value IS NULL THEN 'unknown'
    WHEN s.cart_value < 25  THEN '1: under $25'
    WHEN s.cart_value < 50  THEN '2: $25-49'
    WHEN s.cart_value < 100 THEN '3: $50-99'
    ELSE '4: $100+'
  END AS cart_band,
  COUNT(*) AS users_at_shipping,
  COUNTIF(p.user_pseudo_id IS NOT NULL) AS reached_payment,
  ROUND(SAFE_DIVIDE(COUNTIF(p.user_pseudo_id IS NOT NULL), COUNT(*)) * 100, 1) AS pct_reached_payment
FROM shipping AS s
LEFT JOIN payment AS p USING (user_pseudo_id)
GROUP BY cart_band
ORDER BY cart_band;
