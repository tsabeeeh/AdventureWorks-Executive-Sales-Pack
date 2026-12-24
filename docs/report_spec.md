# Report specification - AdventureWorks executive sales pack (Power BI Desktop)

Enough detail to rebuild the three-page pack as a `.pbix` from the model in `sql/`.
Measures: `docs/dax/exec_sales_pack.dax`.

## 1. Model

Import mode. Nine tables.

| Table | Source | Notes |
|---|---|---|
| Fact Internet Sales | `aw.factinternetsales` | hide all keys; `OrderDate` marked as date |
| Dim Date | `aw.dimdate` | mark as date table on `FullDateAlternateKey`; sort `EnglishMonthName` by `MonthNumberOfYear` |
| Dim Product | `aw.dimproduct` | hide `ProductKey`; `ProductSubcategoryKey` kept visible so blanks are visible in the model |
| Dim Product Subcategory | `aw.dimproductsubcategory` | |
| Dim Product Category | `aw.dimproductcategory` | |
| Dim Customer | `aw.dimcustomer` | only `CustomerKey`, `Gender`, `YearlyIncome`, `EnglishOccupation`, `EnglishEducation` loaded |
| Dim Geography | `aw.dimgeography` | joined to customer, not to the fact |
| Dim Sales Territory | `aw.dimsalesterritory` | |
| Dim Promotion | `aw.dimpromotion` | present but unused - see the discount warning in the README |

Relationships: `Dim Date` 1-* Fact on `OrderDateKey` (active), `DueDateKey` and `ShipDateKey`
inactive; `Dim Product` 1-* Fact; `Dim Product Subcategory` 1-* `Dim Product`;
`Dim Product Category` 1-* `Dim Product Subcategory`; `Dim Customer` 1-* Fact;
`Dim Sales Territory` 1-* Fact; `Dim Geography` 1-* `Dim Customer`.

Single-direction filters throughout. No calculated columns are required.

## 2. Page 1 - Executive summary

Canvas 1280 x 720, white background, navy header band.

| Visual | Type | Fields |
|---|---|---|
| KPI strip | Four cards | `[Revenue]`, `[Gross Profit]`, `[Gross Margin %]`, `[Average Order Value]` for the selected year |
| Revenue by year | Column chart | Axis `Dim Date[CalendarYear]`; values `[Revenue]`; line `[Gross Margin %]` on a secondary axis |
| Growth callout | Card + text | `[Revenue YoY %]` with the prior-year figure in the subtitle |
| Orders and units | Two cards | `[Orders]`, `[Units]` |
| Year slicer | Slicer, single select | `Dim Date[CalendarYear]`, default 2013 |

Formatting: revenue in millions with two decimals, margin with one decimal, no currency symbol on
the axis. Data labels on the column chart only, not the line.

## 3. Page 2 - Territory and product

| Visual | Type | Fields |
|---|---|---|
| Territory table | Matrix | Rows `DimSalesTerritory[SalesTerritoryRegion]`; values `[Revenue]`, `[Gross Margin %]`, `[Territory Revenue Share %]`, `[Territory Rank]` |
| Territory chart | Bar chart | `[Revenue]` by territory, sorted descending, coloured by `SalesTerritoryGroup` |
| Category chart | Bar chart | `[Revenue]` by `DimProductCategory[EnglishProductCategoryName]`, with `[Gross Margin %]` in the tooltip |
| Subcategory detail | Matrix, drill from category | `[Revenue]`, `[Gross Margin %]`, `[Units]` |
| Unallocated revenue | Card | `[Unallocated Revenue %]` - the gap the model check found, on the page rather than in a footnote |

Conditional formatting: margin data bars on the matrix; red font on any margin below 35%.

## 4. Page 3 - Model health

| Visual | Type | Fields |
|---|---|---|
| Check table | Table | `check_id`, `test_name`, `expected`, `actual`, `status` from `qa.model_check`, imported as a small table |
| Orphan cards | Three cards | `[Orphan Product Rows]`, `[Products Without Category]`, `[Unallocated Revenue]` |
| Note | Text box | the three WARN items written out in plain language |

This page is the reason the pack can be defended: every claim on pages 1 and 2 has a check behind
it that a reader can open.

## 5. Refresh and release

1. Load the eleven extracts into `AdventureWorksDW` (staging tables, all `NVARCHAR`).
2. Run `sql/10_model_check.sql`, then `sql/20_exec.sql`.
3. Fail the refresh if `SELECT COUNT(*) FROM qa.model_check WHERE status = 'FAIL'` is greater than
   zero. A WARN does not block the refresh, but it must appear on page 3.
4. Refresh the dataset from the views, not from the staging tables.

## 6. Formatting conventions

* Currency: `$#,0.00` in millions on charts, full value in tables.
* Percentages: one decimal.
* Colour: `#16324F` navy, `#2E86AB` teal, `#E0A526` amber, `#C44536` red for a warning only.
* Every page footer: source line, extract date, and the words "AdventureWorks is a public sample
  database; this is a portfolio project."
