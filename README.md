# Why do shoppers stall at checkout?

**By Venkata Varshini Chilukamarri** · [LinkedIn](https://www.linkedin.com/in/venkata-varshini-chilukamarri-62b1782b7/) · [venkatavarshinic@gmail.com](mailto:venkatavarshinic@gmail.com)

A SQL data study of three months of Google Merchandise Store analytics (Nov 2020 to Jan 2021), using Google's public GA4 sample dataset in BigQuery.

**Interactive write-up and charts:** [Why shoppers stall at checkout](https://venkatavarshinic.github.io/ga4-checkout-analysis/) (source: [docs/index.html](docs/index.html))

## Key findings

1. **About 41% of shoppers who reached the shipping step never entered payment details** (9,714 users at shipping, 5,751 reached payment).
2. **The stall rate fell by more than half in six weeks, then held.** It dropped from 57.0% (week of 2 Nov) to 26.0% (week of 14 Dec) and stayed near 25% through January. I expected holiday shipping deadlines to make the stall worse, and the data rejects that. Because the low rate lasted well past the holidays, a change to the checkout page or to its tracking in early December fits better than seasonality. This data can't separate those two.
3. **Device and country don't explain it.** Desktop (40.8%) and mobile (39.9%) have overlapping 95% intervals, and most top countries fall between 35% and 45%. Italy and China look higher, but with fewer than 160 shoppers each their intervals are too wide to call different.

## Data traps found along the way

| Trap | What I saw | What I did |
|---|---|---|
| Shipping event fires automatically | 9,715 users began checkout and 9,714 added shipping info | Treated the real drop as checkout page to payment |
| Coupon field is empty | All 4,452 orders show no coupon | Dropped my original coupon question instead of reporting a false zero |
| Cart value is missing | Item prices at the shipping step are blank | Couldn't test cart size as a cause; noted as a limitation |
| "(data deleted)" traffic looks too good | It stalls 19.2% vs 43.7% for organic | Flagged it as a privacy-deletion artifact, not a real channel |

## Method

- **Source:** `bigquery-public-data.ga4_obfuscated_sample_ecommerce`, 2020-11-01 to 2021-01-31. Google obfuscates this sample, so some fields hold placeholders.
- **Stall rate:** of unique users who logged `add_shipping_info`, the share who never logged `add_payment_info` within the same group (device, country, traffic source or week).
- **Uncertainty:** 95% Wilson score intervals.
- **Excluded:** the partial first week (only 1 Nov falls in it).

## Repository layout

```
sql/
  01_data_checks.sql        Q1-Q4: event counts, coupon coverage, first funnel
  02_checkout_dropoff.sql   Q5-Q9: funnel by device, week, country, source, cart size
data/                       CSV exports of each query result (q1 ... q9)
analysis/stall_rates.py     Recomputes every rate and interval from the CSVs
docs/index.html             Interactive write-up page (GitHub Pages)
docs/ab_test_plan.md        Follow-up experiment design
```

## Reproduce it

1. Open the [BigQuery console](https://console.cloud.google.com/bigquery) (the free Sandbox works) and run the queries in `sql/`.
2. Or skip that and use the saved exports: `python analysis/stall_rates.py` (Python 3, standard library only).

## Proposed A/B test

To test whether surprise shipping costs cause the stall, I designed an experiment that shows estimated shipping in the cart. It needs about 5,900 cart users (roughly 7 weeks at this store's traffic) to detect a 10% lift in cart-to-purchase conversion. See the full plan, with metrics, sample size and decision rules, in [docs/ab_test_plan.md](docs/ab_test_plan.md).

## Next questions

- Line up the weekly stall rate with the site's release and tag-manager change logs to tell a real improvement from a tracking change.
- Break the checkout page into its form steps to find the exact field where people leave.
- With real cart and coupon data, test whether shipping cost or a missing discount code drives the stall.
