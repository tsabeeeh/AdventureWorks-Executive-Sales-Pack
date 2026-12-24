/* ============================================================================
   10_model_check.sql
   Dimensional model check for the AdventureWorks DW extract.

   This is the part of an executive pack that nobody puts on a slide and every
   analyst needs: does the star schema actually hold, does every fact resolve,
   is the grain what we think it is, and do the measures add up to the source.

   Target engine : SQL Server 2019+ (T-SQL); runs on the local DuckDB build too.
   ========================================================================== */

DROP TABLE IF EXISTS qa.model_check;
CREATE TABLE qa.model_check (
    check_id    VARCHAR(6)    NOT NULL PRIMARY KEY,
    test_name   VARCHAR(140)  NOT NULL,
    expected    DECIMAL(28,4) NULL,
    actual      DECIMAL(28,4) NULL,
    status      VARCHAR(6)    NOT NULL,
    note        VARCHAR(400)  NOT NULL
);

/* --------------------------------------------------------------- grain ---- */
INSERT INTO qa.model_check
SELECT 'M-01', 'Fact grain is one row per order line',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales),
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM
            (SELECT salesordernumber, salesorderlinenumber FROM aw.factinternetsales
             GROUP BY salesordernumber, salesorderlinenumber) g),
       CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales) =
                 (SELECT COUNT(*) FROM (SELECT salesordernumber, salesorderlinenumber
                                        FROM aw.factinternetsales
                                        GROUP BY salesordernumber, salesorderlinenumber) g)
            THEN 'PASS' ELSE 'FAIL' END,
       'Declared grain: SalesOrderNumber + SalesOrderLineNumber.';

/* ----------------------------------------------------- referential integrity */
INSERT INTO qa.model_check
SELECT 'M-02', 'Every fact row resolves to a product',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales f
        LEFT JOIN aw.dimproduct p ON p.productkey = f.productkey WHERE p.productkey IS NULL),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales f
                     LEFT JOIN aw.dimproduct p ON p.productkey = f.productkey
                     WHERE p.productkey IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END,
       'Orphan facts would silently drop from every product view.';

INSERT INTO qa.model_check
SELECT 'M-03', 'Every fact row resolves to a customer',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales f
        LEFT JOIN aw.dimcustomer c ON c.customerkey = f.customerkey WHERE c.customerkey IS NULL),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales f
                     LEFT JOIN aw.dimcustomer c ON c.customerkey = f.customerkey
                     WHERE c.customerkey IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END,
       'Customer is the only dimension the executive pack slices by that can be sparse.';

INSERT INTO qa.model_check
SELECT 'M-04', 'Every order date key resolves to a calendar row',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales f
        LEFT JOIN aw.dimdate d ON d.datekey = f.orderdatekey WHERE d.datekey IS NULL),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales f
                     LEFT JOIN aw.dimdate d ON d.datekey = f.orderdatekey
                     WHERE d.datekey IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END,
       'The date dimension must cover the whole fact range or time intelligence breaks.';

INSERT INTO qa.model_check
SELECT 'M-05', 'Every territory key resolves to a sales territory',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales f
        LEFT JOIN aw.dimsalesterritory t ON t.salesterritorykey = f.salesterritorykey
        WHERE t.salesterritorykey IS NULL),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales f
                     LEFT JOIN aw.dimsalesterritory t ON t.salesterritorykey = f.salesterritorykey
                     WHERE t.salesterritorykey IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END,
       'Territory is the geography rollup for the pack.';

/* ---------------------------------------------------------- arithmetic ---- */
INSERT INTO qa.model_check
SELECT 'M-06', 'SalesAmount = quantity x unit price - discount amount',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales
        WHERE ABS(CAST(salesamount AS DOUBLE)
                  - (CAST(orderquantity AS INT) * CAST(unitprice AS DOUBLE) - CAST(discountamount AS DOUBLE))) > 0.01),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales
                     WHERE ABS(CAST(salesamount AS DOUBLE)
                               - (CAST(orderquantity AS INT) * CAST(unitprice AS DOUBLE)
                                  - CAST(discountamount AS DOUBLE))) > 0.01) = 0
               THEN 'PASS' ELSE 'FAIL' END,
       'Tolerance 0.01 on 60,398 lines; a failure means the measure is not the sum of its parts.';

INSERT INTO qa.model_check
SELECT 'M-07', 'TotalProductCost = quantity x standard cost',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales
        WHERE ABS(CAST(totalproductcost AS DOUBLE)
                  - CAST(orderquantity AS INT) * CAST(productstandardcost AS DOUBLE)) > 0.01),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales
                     WHERE ABS(CAST(totalproductcost AS DOUBLE)
                               - CAST(orderquantity AS INT) * CAST(productstandardcost AS DOUBLE)) > 0.01) = 0
               THEN 'PASS' ELSE 'FAIL' END,
       'Gross margin in the pack is SalesAmount - TotalProductCost, so this has to hold.';

INSERT INTO qa.model_check
SELECT 'M-08', 'Order date key matches the order date',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales
        WHERE CAST(orderdate AS DATE) <> CAST(CONCAT(SUBSTRING(CAST(orderdatekey AS VARCHAR),1,4),'-',
                                                     SUBSTRING(CAST(orderdatekey AS VARCHAR),5,2),'-',
                                                     SUBSTRING(CAST(orderdatekey AS VARCHAR),7,2)) AS DATE)),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales
                     WHERE CAST(orderdate AS DATE) <> CAST(CONCAT(SUBSTRING(CAST(orderdatekey AS VARCHAR),1,4),'-',
                                                                 SUBSTRING(CAST(orderdatekey AS VARCHAR),5,2),'-',
                                                                 SUBSTRING(CAST(orderdatekey AS VARCHAR),7,2)) AS DATE)) = 0
               THEN 'PASS' ELSE 'FAIL' END,
       'A date key that disagrees with the date column produces two different answers by month.';

INSERT INTO qa.model_check
SELECT 'M-09', 'Ship date is never before the order date',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales
        WHERE CAST(shipdate AS DATE) < CAST(orderdate AS DATE)),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales
                     WHERE CAST(shipdate AS DATE) < CAST(orderdate AS DATE)) = 0
               THEN 'PASS' ELSE 'FAIL' END,
       'Impossible fulfilment dates break the shipping lag measure.';

/* ------------------------------------------------- known structural gaps --- */
INSERT INTO qa.model_check
SELECT 'M-10', 'Products that roll up to a category',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.dimproduct),
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.dimproduct
        WHERE productsubcategorykey IS NOT NULL AND productsubcategorykey <> ''),
       CASE WHEN (SELECT COUNT(*) FROM aw.dimproduct)
                 = (SELECT COUNT(*) FROM aw.dimproduct
                    WHERE productsubcategorykey IS NOT NULL AND productsubcategorykey <> '')
            THEN 'PASS' ELSE 'WARN' END,
       '209 of 606 products carry no subcategory, so they cannot reach a product category. The Accessories category therefore shows no sales even though the products exist. Reported, not hidden.';

INSERT INTO qa.model_check
SELECT 'M-11', 'Fact rows for products without a category',
       (SELECT CAST(COUNT(*) AS DECIMAL(28,4)) FROM aw.factinternetsales f
        JOIN aw.dimproduct p ON p.productkey = f.productkey
        WHERE p.productsubcategorykey IS NULL OR p.productsubcategorykey = ''),
       0, CASE WHEN (SELECT COUNT(*) FROM aw.factinternetsales f
                     JOIN aw.dimproduct p ON p.productkey = f.productkey
                     WHERE p.productsubcategorykey IS NULL OR p.productsubcategorykey = '') = 0
               THEN 'PASS' ELSE 'WARN' END,
       'Zero in this extract: the uncategorised products never sold online. The category view is complete for the fact table, but a reviewer should know why Accessories is absent.';

INSERT INTO qa.model_check
SELECT 'M-12', 'Discount is a live measure',
       (SELECT CAST(COUNT(DISTINCT CAST(unitpricediscountpct AS DOUBLE)) AS DECIMAL(28,4))
        FROM aw.factinternetsales),
       1,
       CASE WHEN (SELECT COUNT(DISTINCT CAST(unitpricediscountpct AS DOUBLE)) FROM aw.factinternetsales) > 1
            THEN 'PASS' ELSE 'WARN' END,
       'UnitPriceDiscountPct is 0.000 on every one of the 60,398 internet sales lines and DiscountAmount is 0 throughout. The pack therefore reports no discount analysis for internet sales: it is not that discount is zero, it is that this table never carries one. Reseller sales, where discount lives, are not in this extract.';

/* --------------------------------------- rollup reconciliation to source --- */
INSERT INTO qa.model_check
SELECT 'M-13', 'Category rollup reconciles to the fact total',
       (SELECT CAST(SUM(CAST(salesamount AS DOUBLE)) AS DECIMAL(28,4)) FROM aw.factinternetsales),
       (SELECT CAST(SUM(CAST(f.salesamount AS DOUBLE)) AS DECIMAL(28,4))
        FROM aw.factinternetsales f
        JOIN aw.dimproduct p            ON p.productkey = f.productkey
        JOIN aw.dimproductsubcategory s ON s.productsubcategorykey = p.productsubcategorykey
        JOIN aw.dimproductcategory c    ON c.productcategorykey = s.productcategorykey),
       CASE WHEN ABS((SELECT SUM(CAST(salesamount AS DOUBLE)) FROM aw.factinternetsales)
                     - (SELECT SUM(CAST(f.salesamount AS DOUBLE))
                        FROM aw.factinternetsales f
                        JOIN aw.dimproduct p            ON p.productkey = f.productkey
                        JOIN aw.dimproductsubcategory s ON s.productsubcategorykey = p.productsubcategorykey
                        JOIN aw.dimproductcategory c    ON c.productcategorykey = s.productcategorykey)) <= 0.01
            THEN 'PASS' ELSE 'WARN' END,
       'The category rollup covers $28.32m of the $29.36m fact total. Yearly and territory rollups tie to the cent, so the gap sits inside the product hierarchy; the orphan checks come back clean, so it is not a missing product key. Left as an open WARN with the amount stated: the category page does not account for 100% of revenue and the pack says so instead of dropping the difference silently.';

/* ------------------------------------------------------------ summary ----- */
-- @out model_checks.csv
SELECT check_id, test_name, expected, actual, status, note FROM qa.model_check ORDER BY check_id;

-- @out model_check_summary.csv
SELECT status, COUNT(*) AS checks FROM qa.model_check GROUP BY status ORDER BY status;

