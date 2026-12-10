# A/B test plan: show shipping cost in the cart

**Author:** Venkata Varshini Chilukamarri · Follow-up to the [checkout stall study](../README.md)

## Why this test

The study found that about 41% of shoppers who reach the shipping step never enter payment details, and that device and country don't explain it. A common reason shoppers abandon at this point is a surprise cost. On this store, the shipping cost first appears at checkout. If the surprise is what stops people, showing an estimated shipping cost earlier should reduce the stall without hurting sales.

## Hypothesis

Showing an estimated shipping cost in the cart, before checkout, will raise the share of cart users who complete a purchase, because fewer shoppers will meet an unexpected cost at the shipping step.

- **H0:** cart-to-purchase conversion is the same in both groups.
- **H1:** it differs (two-sided test, so a drop is also caught).

## Variants

| Group | What shoppers see |
|---|---|
| **A, control** | The current cart. Shipping cost appears only at checkout. |
| **B, treatment** | The cart shows "Estimated shipping: $X to [region]", based on the shopper's location and cart, plus the free-shipping threshold if there is one. |

- **Who:** every user who adds an item to the cart.
- **Split:** 50/50, randomized by user ID (GA4's `user_pseudo_id`) so each shopper always sees the same version.

## Metrics

| Type | Metric | Baseline from the data |
|---|---|---|
| **Primary** | Cart-to-purchase conversion: users who purchase ÷ users who add to cart | **35.2%** (4,419 of 12,545) |
| Secondary | Stall rate: users at the shipping step who never reach payment | 40.8% overall, about 26.5% since mid-December |
| Secondary | Revenue per cart user | Measure in the pre-period |
| **Guardrail** | Add-to-cart rate among item viewers (earlier costs may scare people off before they add to the cart) | 20.5% (12,545 of 61,252) |
| **Guardrail** | Average order value | Measure in the pre-period |

## Sample size and duration

- 95% confidence (alpha 0.05, two-sided), 80% power.
- **Minimum detectable effect:** a 10% relative lift, from 35.2% to 38.7%.
- **Users needed:** 2,948 cart users per group, **5,896 in total**.
- **Traffic:** about 955 cart users a week, based on 12,545 over the 13-week sample.
- **Duration:** about **6.2 weeks**, rounded up to **7 full weeks** so every day of the week is covered equally.

A smaller 5% lift would need about 11,700 users per group, or roughly 24 weeks at this traffic, which is too long. If a 10% lift is unrealistic, the store would need to send more traffic into the test, or test on a higher-traffic page.

**Timing:** avoid starting between late November and mid-December. The study showed the stall rate shifting during those weeks, and holiday traffic would mix with the treatment effect.

## How to read the results

1. **Check the split first (sample ratio mismatch).** Run a chi-square test on the group sizes. If the split is clearly off 50/50, stop: something in the assignment is broken.
2. **Check the guardrails.** If the add-to-cart rate or average order value drops significantly in B, don't ship, even if the primary metric improves.
3. **Primary result.** Report the difference in conversion with its 95% confidence interval.
   - The interval is fully above zero and guardrails hold: ship B.
   - The interval crosses zero: no proven effect. Report the interval as the range of plausible effects.
   - The interval is fully below zero: keep A. Showing the cost early hurts.
4. **Don't peek.** Decide only at the planned sample size. Stopping early when results look good inflates false positives.
5. **Segments.** Device and region splits are for learning only. With 15 countries, some will look different by chance.

## Follow-up test: verified coupon codes at the shipping step

The study's coupon field was empty, so coupons couldn't be analysed. A natural next test is to show **one verified, working promo code** at the shipping step, the kind of code a tool like SimplyCodes checks before showing it. A shopper who meets a shipping cost and then a dead code may abandon. A shopper who finds a code that works may not.

- **Primary metric:** shipping-to-payment conversion.
- **Guardrails:** margin per order (discounts cost money) and the coupon failure rate.
- Run it after the shipping test, not at the same time, so the two effects don't mix.
