# Why do shoppers stall at checkout?

**By Venkata Varshini Chilukamarri** · [LinkedIn](https://www.linkedin.com/in/venkata-varshini-chilukamarri-62b1782b7/) · [venkatavarshinic@gmail.com](mailto:venkatavarshinic@gmail.com)

A SQL data study of three months of Google Merchandise Store analytics (Nov 2020 to Jan 2021), using Google's public GA4 sample dataset in BigQuery.

**Interactive write-up and charts:** [Why shoppers stall at checkout](https://venkatavarshinic.github.io/ga4-checkout-analysis/) (source: [docs/index.html](docs/index.html))

## Claims tested

Each finding below starts from a claim I expected to hold, the test I ran, what the data shows, and where the evidence stops. Every number comes from a CSV in [data/](data/) and is recomputed by `python analysis/stall_rates.py`.

### 1. "A large share of shoppers quit between shipping and payment"

- **Test:** count unique users who logged `add_shipping_info` and the share who never logged `add_payment_info` ([q1_events.csv](data/q1_events.csv)).
- **Evidence:** 9,714 users reached shipping and 5,751 reached payment, so **40.8% stalled** (about 41%).
- **Limit:** this is event-level tracking in an obfuscated sample. It shows *where* people stop, not *why*.

### 2. "Holiday shipping deadlines make the stall worse"

- **Test:** weekly stall rate with 95% Wilson intervals, November to January ([q6_week.csv](data/q6_week.csv)).
- **Evidence:** the claim is **not supported**. The rate fell from 57.0% (week of 2 Nov) to 26.0% (week of 14 Dec), and the intervals for those weeks don't overlap. It then stayed between 23.7% and 26.9% in every later week except the week of 4 Jan (33.3%).
- **Limit:** a drop that outlasts the holidays fits a change to the checkout page *or* to its tracking in early December better than seasonality, but this data can't tell those two apart. Release and tag-manager logs would.

### 3. "Mobile shoppers, or shoppers in certain countries, stall more"

- **Test:** stall rate by device and by the top 15 countries, with 95% Wilson intervals ([q5_device.csv](data/q5_device.csv), [q7_country.csv](data/q7_country.csv)).
- **Evidence:** **no detectable difference by device.** Desktop (40.8%, CI 39.5-42.1) and mobile (39.9%, CI 38.3-41.4) overlap. 11 of the 15 countries fall between 35% and 45%. Italy (51.6%) and China (49.7%) look higher, but with 126 and 157 shoppers their intervals still overlap the US (41.6%, CI 40.1-43.1).
- **Limit:** "no detectable difference" is not "no difference". Small countries have wide intervals, so a real gap of a few points could be missed.

## Claims I could not test, and why

Checking the data before trusting it stopped three questions I had planned to answer.

| Claim I wanted to test | What the data showed | What I did |
|---|---|---|
| Shoppers abandon at the shipping form | 9,715 users began checkout and 9,714 added shipping info ([q1](data/q1_events.csv)), so the shipping event appears to fire automatically with checkout | Treated the real drop as checkout page to payment, not as a shipping-form drop |
| Missing coupon codes drive the stall | All 4,452 transactions show no or unknown coupon ([q2](data/q2_coupons.csv)) | Dropped the coupon question instead of reporting a false zero |
| Bigger carts stall less | Item prices at the shipping step are blank for all 9,714 users ([q9](data/q9_cart.csv)) | Couldn't test cart size; listed as a limit |
| One traffic source converts far better | "(data deleted)" traffic stalls 19.2% vs 43.7% for organic ([q8](data/q8_medium.csv)) | Treated it as a likely privacy-deletion artifact, not a real channel, and left it out of the findings |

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

The study shows *where* shoppers stall, not *why*. To test one possible cause, surprise shipping costs, I designed (but have not run) an experiment that shows estimated shipping in the cart. It needs about 5,900 cart users (roughly 7 weeks at this store's traffic) to detect a 10% lift in cart-to-purchase conversion. See the full plan, with metrics, sample size and decision rules, in [docs/ab_test_plan.md](docs/ab_test_plan.md).

## Next questions

- Line up the weekly stall rate with the site's release and tag-manager change logs to tell a real improvement from a tracking change.
- Break the checkout page into its form steps to find the exact field where people leave.
- With real cart and coupon data, test whether shipping cost or a missing discount code drives the stall.

## Limits of this study

- Google's sample is obfuscated, so some fields hold placeholders and counts may not match the live store.
- Three months of one store. The findings describe this store in this window, not e-commerce in general.
- Observational data. Nothing here proves a cause; the A/B plan is how a cause would be tested.
- Users are counted with `user_pseudo_id`, so one person on two devices counts twice.
