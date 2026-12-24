/* ============================================================================
   20_exec.sql
   The queries behind the three-page AdventureWorks executive sales pack.
   Every visual and every number in the README is read from these result sets.

   Target engine : SQL Server 2019+ (T-SQL); runs on the local DuckDB build too.
   ========================================================================== */

/* ------------------------------------------------------------ page 1 ------ */
-- @out yearly.csv
SELECT d.calendaryear AS year_no,
       COUNT(*)                                                          AS order_lines,
       COUNT(DISTINCT f.salesordernumber)                                AS orders,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(18,2))         AS revenue,
       CAST(SUM(CAST(f.totalproductcost AS DOUBLE)) AS DECIMAL(18,2))    AS product_cost,
       CAST(SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE)) AS DECIMAL(18,2)) AS gross_profit,
       CAST(100.0 * SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE))
            / SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(9,2))        AS margin_pct,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) / COUNT(DISTINCT f.salesordernumber) AS DECIMAL(18,2)) AS avg_order_value
FROM aw.factinternetsales f
JOIN aw.dimdate d ON d.datekey = f.orderdatekey
GROUP BY d.calendaryear
ORDER BY d.calendaryear;

-- @out monthly.csv
SELECT d.calendaryear AS year_no, d.monthnumberofyear AS month_no, d.englishmonthname AS month_name,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(18,2))      AS revenue,
       CAST(SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE)) AS DECIMAL(18,2)) AS gross_profit,
       COUNT(DISTINCT f.salesordernumber)                             AS orders
FROM aw.factinternetsales f
JOIN aw.dimdate d ON d.datekey = f.orderdatekey
GROUP BY d.calendaryear, d.monthnumberofyear, d.englishmonthname
ORDER BY d.calendaryear, d.monthnumberofyear;

/* ------------------------------------------------------------ page 2 ------ */
-- @out territory.csv
SELECT t.salesterritoryregion AS territory,
       t.salesterritorycountry AS country,
       t.salesterritorygroup   AS territory_group,
       COUNT(*)                                                       AS order_lines,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(18,2))      AS revenue,
       CAST(SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE)) AS DECIMAL(18,2)) AS gross_profit,
       CAST(100.0 * SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE))
            / SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(9,2))     AS margin_pct,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) / COUNT(DISTINCT f.salesordernumber) AS DECIMAL(18,2)) AS avg_order_value
FROM aw.factinternetsales f
JOIN aw.dimsalesterritory t ON t.salesterritorykey = f.salesterritorykey
GROUP BY t.salesterritoryregion, t.salesterritorycountry, t.salesterritorygroup
ORDER BY revenue DESC;

/* ------------------------------------------------------------ page 3 ------ */
-- @out category.csv
SELECT c.englishproductcategoryname AS category,
       COUNT(*)                                                       AS order_lines,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(18,2))      AS revenue,
       CAST(SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE)) AS DECIMAL(18,2)) AS gross_profit,
       CAST(100.0 * SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE))
            / SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(9,2))     AS margin_pct,
       CAST(SUM(CAST(f.orderquantity AS INT)) AS DECIMAL(18,0))       AS units
FROM aw.factinternetsales f
JOIN aw.dimproduct p            ON p.productkey = f.productkey
JOIN aw.dimproductsubcategory s ON s.productsubcategorykey = p.productsubcategorykey
JOIN aw.dimproductcategory c    ON c.productcategorykey = s.productcategorykey
GROUP BY c.englishproductcategoryname
ORDER BY revenue DESC;

-- @out subcategory.csv
SELECT c.englishproductcategoryname AS category,
       s.englishproductsubcategoryname AS subcategory,
       COUNT(*)                                                       AS order_lines,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(18,2))      AS revenue,
       CAST(100.0 * SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE))
            / SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(9,2))     AS margin_pct
FROM aw.factinternetsales f
JOIN aw.dimproduct p            ON p.productkey = f.productkey
JOIN aw.dimproductsubcategory s ON s.productsubcategorykey = p.productsubcategorykey
JOIN aw.dimproductcategory c    ON c.productcategorykey = s.productcategorykey
GROUP BY c.englishproductcategoryname, s.englishproductsubcategoryname
ORDER BY revenue DESC;

-- @out top_products.csv
SELECT p.englishproductname AS product,
       s.englishproductsubcategoryname AS subcategory,
       COUNT(*)                                                       AS order_lines,
       CAST(SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(18,2))      AS revenue,
       CAST(100.0 * SUM(CAST(f.salesamount AS DOUBLE) - CAST(f.totalproductcost AS DOUBLE))
            / SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(9,2))     AS margin_pct,
       CAST(AVG(CAST(f.unitprice AS DOUBLE)) AS DECIMAL(18,2))        AS avg_unit_price
FROM aw.factinternetsales f
JOIN aw.dimproduct p            ON p.productkey = f.productkey
JOIN aw.dimproductsubcategory s ON s.productsubcategorykey = p.productsubcategorykey
GROUP BY p.englishproductname, s.englishproductsubcategoryname
ORDER BY revenue DESC;

/* --------------------------------------------- reconciliation to source --- */
-- @out reconcile_source.csv
SELECT 'fact total revenue' AS measure,
       CAST(SUM(CAST(salesamount AS DOUBLE)) AS DECIMAL(18,2)) AS value
FROM aw.factinternetsales
UNION ALL
SELECT 'sum of yearly totals', CAST(SUM(revenue) AS DECIMAL(18,2))
FROM (SELECT CAST(SUM(CAST(salesamount AS DOUBLE)) AS DECIMAL(18,2)) AS revenue
      FROM aw.factinternetsales f JOIN aw.dimdate d ON d.datekey = f.orderdatekey
      GROUP BY d.calendaryear) y
UNION ALL
SELECT 'sum of territory totals', CAST(SUM(revenue) AS DECIMAL(18,2))
FROM (SELECT CAST(SUM(CAST(salesamount AS DOUBLE)) AS DECIMAL(18,2)) AS revenue
      FROM aw.factinternetsales f JOIN aw.dimsalesterritory t ON t.salesterritorykey = f.salesterritorykey
      GROUP BY t.salesterritoryregion) t
UNION ALL
SELECT 'sum of category totals', CAST(SUM(revenue) AS DECIMAL(18,2))
FROM (SELECT CAST(SUM(CAST(salesamount AS DOUBLE)) AS DECIMAL(18,2)) AS revenue
      FROM aw.factinternetsales f
      JOIN aw.dimproduct p            ON p.productkey = f.productkey
      JOIN aw.dimproductsubcategory s ON s.productsubcategorykey = p.productsubcategorykey
      JOIN aw.dimproductcategory c    ON c.productcategorykey = s.productcategorykey
      GROUP BY c.englishproductcategoryname) c;
