# AdventureWorks executive sales pack

A public-data portfolio project: an executive sales pack built on Microsoft's AdventureWorks DW
sample warehouse - a dimensional model check, a DAX measure layer, a three-page report
specification, and a reconciliation back to the source.

**This is a portfolio project built on a public Microsoft sample database. AdventureWorks is
fictional; this is not client work and not a real company's results.**

![Revenue by year](previews/01_revenue_by_year.png)

## The business ask

"The board pack says revenue grew and margin held. I want the same three pages every quarter:
where the money came from, which territories and product lines carry it, and how much of it we
actually keep. If the numbers do not tie to the warehouse, I would rather know before the meeting
than during it."

## The data

| | |
|---|---|
| Source | Microsoft **AdventureWorks DW** sample data warehouse (public sample database) |
| Tables used | FactInternetSales, DimProduct, DimProductSubcategory, DimProductCategory, DimCustomer, DimGeography, DimSalesTerritory, DimDate, DimPromotion, DimSalesReason, FactInternetSalesReason |
| Extract | `FactInternetSales` 2010-12-29 to 2014-01-28, **60,398 order lines**, 27,659 orders |
| Extract provider | `datawizardsai/AdventureworksDW` table exports (pipe-delimited SQL Server `bcp` output) |
| Pulled | 24 December 2026 |
| Revenue in the fact | **$29,358,677.22** |

## What the pack says

| Finding | Figure |
|---|---|
| **2013 is the year.** | $16.35m of the $29.36m total, against $5.84m in 2012 and $7.08m in 2011. |
| **Margin is stable, not improving.** | Gross margin 40.2% (2011), 41.6% (2012), 41.4% (2013) - the business nearly tripled and the economics barely moved. |
| **Australia is the largest territory by a distance.** | $9.06m at 40.7% margin - twice Southwest ($5.72m at 41.5%) and two and a half times Northwest ($3.65m). |
| **Components outsell Bikes and carry a lower margin.** | Components $14.52m at 38.1% on 8,068 units; Bikes $9.95m at 45.3% on 4,970; Clothing $3.84m at 37.8%. |
| **The volume category is not the margin category.** | Components move 62% more units than Bikes at seven points less margin - the pricing conversation belongs to Bikes, the cost conversation to Components. |

## The dimensional model check

`sql/10_model_check.sql` writes `qa.model_check` and the pack publishes the result rather than
assuming it. **10 pass, 3 warn, 0 fail.**

| Check | Result |
|---|---|
| M-01 fact grain is one row per order line | PASS |
| M-02 / M-03 / M-04 / M-05 every fact resolves to product, customer, date, territory | PASS (zero orphans on all four) |
| M-06 `SalesAmount = qty x unit price - discount` | PASS on all 60,398 lines |
| M-07 `TotalProductCost = qty x standard cost` | PASS on all 60,398 lines |
| M-08 order date key matches the order date | PASS |
| M-09 ship date never before order date | PASS |
| M-10 every product rolls up to a category | **WARN** - 209 of 606 products carry no subcategory, so they cannot reach a category |
| M-11 fact rows for uncategorised products | PASS - zero, so the category view is complete for the fact table even though Accessories is absent |
| M-12 discount is a live measure | **WARN** - `UnitPriceDiscountPct` is 0.000 on every line and `DiscountAmount` is 0 throughout |
| M-13 category rollup reconciles to the fact total | **WARN** - the rollup covers $28.32m of $29.36m |

The two warnings that matter to a reader of the pack:

* **There is no discount analysis for internet sales.** It is not that discount is zero; this
  table never carries one. Reseller sales, where AdventureWorks puts volume discounts, are not in
  this extract. Saying "discount had no effect" would be wrong.
* **The category page does not account for 100% of revenue.** $1.04m (3.5%) sits outside the
  category rollup. The yearly and territory rollups tie to the cent, and the orphan checks come
  back clean, so it is not a missing product key - the gap is inside the product hierarchy and is
  left as an open WARN with the amount stated rather than dropped silently.

`output/reconcile_source.csv` holds the reconciliation:

| Rollup | Revenue |
|---|---|
| Fact total | 29,358,677.22 |
| Sum of yearly totals | 29,358,677.23 |
| Sum of territory totals | 29,358,677.21 |
| Sum of category totals | 28,318,144.65 |

## The three pages

1. **Executive summary** - revenue, gross profit, margin %, orders, average order value by year,
   with the 2013 story in one sentence. `previews/01_revenue_by_year.png`
2. **Territory and product** - revenue and margin by sales territory, then by product category
   and subcategory. `previews/02_territory.png`, `previews/03_category.png`
3. **Model health** - the check table, so the pack can be defended. `previews/04_model_check.png`

The rebuild instructions are in `docs/report_spec.md`; the measures are in
`docs/dax/exec_sales_pack.dax`.

## Repository layout

```
sql/
  10_model_check.sql     thirteen model checks and the reconciliation rollups
  20_exec.sql            every query behind every visual, plus the source reconciliation
docs/
  report_spec.md         page-by-page Power BI specification
  dax/exec_sales_pack.dax  the DAX measure layer
tools/
  build_local_db.py      build the local DuckDB copy of the eleven table extracts
  run_sql.py             execute sql/*.sql (T-SQL) against it
  make_pack.py           render the previews from output/*.csv
data/
  pull_adventureworks.sh download and convert the eleven table extracts
output/                  yearly, monthly, territory, category, subcategory, top products, checks
previews/                the four images in this README
```

## How to run it

```bash
bash data/pull_adventureworks.sh                 # eleven table extracts (~30 MB)
python3 tools/build_local_db.py                  # loads them into DuckDB
python3 tools/run_sql.py                         # runs sql/*.sql, writes output/*.csv
python3 tools/make_pack.py                       # renders previews/*.png
```

On SQL Server, load the same tables into a database called `AdventureWorksDW` and run the two
scripts in `sql/` in order. `tools/tsql_dialect.md` lists the rewrites the local runner applies.

## What I could not verify

* **The $1.04m category gap is unexplained.** Reported as a WARN, quantified, and left open. A
  real engagement would chase it into the product hierarchy before publishing a category page.
* **The extract is internet sales only.** Reseller sales, quotas and budgets are not in it, so the
  pack cannot answer "are we ahead of plan" - only "what did we sell".
* **Currency is single.** `CurrencyKey` varies in the fact but the extract has no DimCurrency
  table, so every figure is treated as one currency. AdventureWorks' own amounts are already in
  the report currency, but that assumption is not tested here.
* **The Power BI report itself is specified, not built.** The DAX file and the spec are complete
  enough to rebuild the three pages; the images here come from the SQL result sets so every pixel
  is reproducible from this repository.

## Skills this demonstrates

Dimensional model validation, T-SQL over a star schema, DAX and Power BI report design, executive
reporting judgement, and the habit of publishing a WARN with its amount instead of smoothing it
away.
