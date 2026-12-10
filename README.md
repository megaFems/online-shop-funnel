# Online Shop Funnel

**Where does an online shop lose most of its buyers, and which fix would bring back the most money?**

I followed every visit to the Google Merchandise Store, a real online shop, through ten weeks of its Google Analytics 4 data (16 Nov 2020 to 24 Jan 2021), step by step from looking at a product to paying for it.

## The answer

Of the 59,443 visits where someone looked at a product, only 3,935 ended in a payment: **about 1 in 15**. Those visits brought in **$289,263** from 4,364 orders.

The biggest leak is the very first step. **7 in 10 visitors who look at a product never add anything to the cart**, and this is true in every season I checked. If the product page kept just 5 more visitors in every 100, the shop would have made about **$50,400 more** over the ten weeks (686 extra orders). That is almost double the next best fix.

![Funnel page of the report](powerbi/export/page1.png)

| If this step kept 5 more visitors in every 100... | Extra orders | Extra sales (10 weeks) |
|---|---:|---:|
| **Product page → cart** | **686** | **$50,418** |
| Cart → checkout | 394 | $28,987 |
| Shipping details → payment details | 307 | $22,591 |
| Payment details → paid | 272 | $20,021 |

Each row is one change on its own, so the rows don't add up to one total. They are estimates, not forecasts.

## My recommendation to the shop

1. **Start with the product page.** It loses the most visitors and the most money. I would test what stops people adding to the cart: how clear the price is, when delivery costs show up, whether stock is shown, and how easy the button is to find.
2. **Then look at the cart.** Half of the carts never reach checkout, worth about $29,000 at the same 5-point improvement.
3. **The end of checkout already works well.** Once someone enters payment details, 72% go on to pay, so it is not where I would spend money first.

## What else the data showed

| Season | Visits | Viewers who paid | Viewers who added to cart |
|---|---:|---:|---:|
| Holiday peak (16 Nov to 20 Dec) | 156,922 | 7.7% | 32% |
| Christmas lull (21 Dec to 10 Jan) | 71,556 | 4.6% | 25% |
| January (11 to 24 Jan) | 55,185 | 5.3% | 23% |

- **Mobile is not the problem.** Mobile visitors who viewed a product paid slightly more often (6.9%) than desktop visitors (6.5%).
- **Countries behave alike.** Most large countries buy at 6 to 7% of viewers; the smaller ones swing more because there are fewer visits.
- **Payment got better from mid-December.** The share of shoppers moving from shipping details to payment details rose from about 44 to 56% in November to 64 to 76% afterwards. The data doesn't say why, so I report it without a cause.

![Where visitors drop](powerbi/export/page2.png)

![What-if: the value of each fix](powerbi/export/page3.png)

The full report is in [powerbi/export/online_shop_funnel.pdf](powerbi/export/online_shop_funnel.pdf).

## How I checked the data

The numbers above are only worth something if the data underneath is right, so I tested it at every stage. These are the problems I found and what I did about each one:

- **Tables went empty while every check passed.** My first build split the main table by date. The free BigQuery tier deletes date sections older than 60 days, so all the 2020 and 2021 data disappeared, yet every check still passed because checks on an empty table have nothing to fail on. I stopped splitting by date and added two checks: every source event must reach the first table, and the final table can never be empty.
- **Some orders were recorded twice.** 314 orders appeared twice with the same order ID, in the same visit, with the same totals and the same items, mostly less than a second apart. I counted each of those once, which removed $21,518 of double-counted revenue. Visits with two different order IDs I kept as two real orders.
- **The last week lost its revenue.** In the final week of January, 240 of 343 orders had no revenue at all, against 0 to 11% in normal weeks. Add-to-cart events also only start on 16 November. So I limited the analysis to the 10 complete weeks between them, and added checks that stop the run if a week has no cart events or too many orders without revenue (more than 25%).
- **The shop referred visitors to itself.** 57,596 visits came from the shop's own web addresses, which would have made "referral" look like the best channel. I gave them their own group, "Store's own site", so they don't distort the comparison.
- **Some values are hidden.** This is an obfuscated sample: some fields show placeholders such as `<Other>`, `(data deleted)`, NULL or empty text. Where a visit's traffic source is hidden, I grouped it as "Hidden in sample" rather than guess.

In total, 33 checks run every time the models are built, and the run stops if any of them fails. They check, among other things, that the funnel never grows from one step to the next, that revenue matches the source within 1%, that the paid step matches the order count, and that the three seasons add up to the full ten weeks.

## How I measured it

- **A visit** is one session: the same browser (`user_pseudo_id`) and session number (`ga_session_id`).
- **The steps** are product view, add to cart, begin checkout, add shipping details, add payment details and purchase. Each visit counts at every step up to the furthest one it reached, so a visit that paid counts at all six.
- **Conversion** is paid visits divided by visits that viewed a product.
- **Orders** are counted once per order ID per visit. **Revenue** is the order's purchase revenue, or the sum of its items where that is missing.
- **The what-if** raises one step's rate by 5 percentage points, follows the extra visitors through the rest of the funnel at today's rates, and values each extra paying visit at $73.51, the average over the ten weeks.

## Limits to keep in mind

- **Ten weeks around Christmas 2020**, during the pandemic. Shopping then was not typical, which is why I split the results by season instead of treating them as a normal quarter.
- **Sample data.** Google obfuscated this dataset, so some values are placeholders and the totals are not the shop's real accounts.
- **Begin checkout and shipping details** fire together almost every time, so they work as one step. I left that step out of the what-if.
- **Duplicates** were judged on matching order ID, visit, totals and items. The data has no field that proves two events were the same click, so a few may have been real repeat orders.

## How it's built

```
BigQuery public dataset (GA4 events, 4.3 million rows)
  → stg_ga4__events   one clean row per event, Nov 2020 to Jan 2021
  → int_sessions      one row per visit, with its furthest step and channel
  → int_purchases     one row per order, duplicates removed
  → fct_sessions      visits with orders, revenue and season
  → mart_funnel       step counts by season, device, channel, country and week
  → mart_recovery     the what-if for each step, for the 10 weeks and each season
  → Power BI          three-page report built on the two marts
```

The models are written in dbt and run on BigQuery's free tier. A full build reads about 2.2 GB and takes about a minute and a half.

### Running it yourself

You need a Google Cloud project with BigQuery (the free sandbox works), a service-account key with BigQuery access, and Python with `dbt-bigquery` installed.

```powershell
pip install dbt-bigquery
cd dbt
$env:DBT_BQ_PROJECT = "your-project-id"
$env:DBT_BQ_KEYFILE = "C:\path\to\your-key.json"
dbt build --profiles-dir .
```

`dbt build` creates the tables in a dataset called `funnel` and runs all 33 checks. Keep the key file outside this folder and never commit it.

### What's in this repo

- `dbt/models/` the SQL models, from staging to the two marts
- `dbt/tests/` the custom checks described above
- `powerbi/` the Power BI file and the exported report

## Data source

Source: Google Analytics 4 sample dataset (Google Merchandise Store), BigQuery public datasets (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`). The data is an obfuscated sample, with placeholder values such as `<Other>`, NULL and empty text in some fields. This repo holds no raw event data, only my SQL and summary results.

---

If your shop has data like this, I'd be glad to look at it.

© 2026 Foluso Oluwafemi. The code and write-up are shared for viewing; please ask before reusing them. Data sources keep their own licences, credited above.
