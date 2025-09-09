SELECT
    *
FROM
    dim_product;

SELECT
    *
FROM
    fact_forecast_monthly;

ALTER TABLE fact_sales_monthly CONVERT TO CHARACTER
SET
    utf8mb4 COLLATE utf8mb4_unicode_ci;

SELECT
    fsm.`date`,
    dp.product_code,
    dp.product,
    dp.variant,
    fsm.sold_quantity,
    ROUND(fgp.gross_price, 2),
    ROUND(fgp.gross_price * fsm.sold_quantity, 2) AS total_gross_price
FROM
    fact_sales_monthly fsm
    JOIN dim_product dp USING (product_code)
    JOIN fact_gross_price fgp ON fgp.product_code = fsm.product_code
    AND fgp.fiscal_year = get_fiscal_year (fsm.`date`)
WHERE
    fsm.customer_code = 90002002
    AND get_fiscal_year (fsm.`date`) = 2021
ORDER BY
    fsm.`date` ASC;

SELECT
    fsm.`date` AS 'month',
    SUM(ROUND(fgp.gross_price * fsm.sold_quantity, 2)) AS total_gross_price
FROM
    fact_sales_monthly fsm
    JOIN fact_gross_price fgp ON fgp.product_code = fsm.product_code
    AND fgp.fiscal_year = get_fiscal_year (fsm.`date`)
WHERE
    fsm.customer_code = 90002002
GROUP BY
    fsm.`date`
ORDER BY
    fsm.`date` ASC;

SELECT
    get_fiscal_year (fsm.`date`) AS fiscal_year,
    SUM(ROUND(fsm.sold_quantity * gp.gross_price, 2)) AS gross_sales
FROM
    fact_sales_monthly fsm
    JOIN fact_gross_price gp ON gp.fiscal_year = get_fiscal_year (fsm.`date`)
    AND gp.product_code = fsm.product_code
WHERE
    fsm.customer_code = 90002002
GROUP BY
    fiscal_year
ORDER BY
    fiscal_year ASC;

CALL monthly_gross_sales_by_customer ('90002002,90002008');

CALL monthly_gross_sales_by_customer ('90002002,90002008');

SELECT
    c.market,
    CASE
        WHEN SUM(fsm.sold_quantity * gp.gross_price) > 5000000 THEN 'Gold'
        ELSE 'Silver'
    END AS category
FROM
    fact_sales_monthly fsm
    JOIN dim_customer c USING (customer_code)
    JOIN fact_gross_price gp USING (product_code)
WHERE
    market = 'India'
    AND get_fiscal_year (fsm.`date`) = 2022
GROUP BY
    c.market;

USE gdb0041;

SELECT
    *
FROM
    dim_customer;

-- CALL assign_market_badge('India', 2021, @badge);
-- SELECT @badge;
SELECT
    customer_code
FROM
    dim_customer
WHERE
    customer LIKE 'Amazon';

SELECT
    *,
    ROUND(
        gross_price * sold_quantity * (1 - pre_invoice_discount_pct),
        2
    ) AS net_invoice_sales,
    (po.discounts_pct + po.other_deductions_pct) AS post_invoice_deductions_pct,
    ROUND(
        pre.n * (1 - po.discounts_pct) * (1 - po.other_deductions_pct),
        2
    ) AS net_sales
FROM
    sales_pre_invoice_deductions pre
    JOIN fact_post_invoice_deductions po USING (customer_code, product_code, `date`);

SELECT
    *
FROM
    sales_pre_invoice_deductions;

SELECT
    *
FROM
    post_invoice_discount;

SELECT
    *
FROM
    net_sales;

SELECT
    market,
    ROUND(SUM(net_sales), 2) AS 'net_sales (in M)'
FROM
    net_sales
GROUP BY
    market
ORDER BY
    SUM(net_sales) DESC
LIMIT
    5;

CALL gdb0041.top_n_markets_by_net_sales (2020, 3);

SELECT
    customer_code,
    ROUND(SUM(net_sales) / 1000000, 2) AS 'net_sales (in M)'
FROM
    gdb0041.net_sales
GROUP BY
    customer_code
ORDER BY
    ROUND(SUM(net_sales), 2) DESC
LIMIT
    5;

WITH
    total_sales AS (
        SELECT
            SUM(net_sales) AS total
        FROM
            net_sales
        WHERE
            fiscal_year = 2021
    )
SELECT
    c.customer,
    s.net_sales,
    s.net_sales * 100.0 / ts.total AS net_sales_pct
FROM
    net_sales s
    JOIN dim_customer c ON s.customer_code = c.customer_code
    CROSS JOIN total_sales ts
WHERE
    s.fiscal_year = 2021
ORDER BY
    net_sales_pct DESC;

WITH
    qty_sold AS (
        SELECT
            s.division,
            dp.product,
            SUM(s.sold_quantity) AS total_qty_sold
        FROM
            net_sales s
            JOIN dim_product dp USING (product_code)
        WHERE
            fiscal_year = 2021
        GROUP BY
            s.division,
            dp.product
        ORDER BY
            total_qty_sold DESC
    )
SELECT
    *,
    RANK() OVER (
        PARTITION BY
            division
        ORDER BY
            total_qty_sold DESC
    ) AS rank
FROM
    qty_sold
WHERE
    rank <= 3;

WITH
    top_markets AS (
        SELECT
            region,
            market,
            SUM(total_gross_price) AS gross_sales
        FROM
            net_sales
        WHERE
            fiscal_year = 2021
        GROUP BY
            market,
            region
    )
SELECT
    *
FROM
    (
        SELECT
            *,
            DENSE_RANK() OVER (
                PARTITION BY
                    region
                ORDER BY
                    gross_sales DESC
            ) AS pos
        FROM
            top_markets
    ) AS ranked_markets
WHERE
    pos <= 2;