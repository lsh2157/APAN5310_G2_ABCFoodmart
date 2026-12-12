-- APAN 5310 | Group 2: ABC Foodmart
-- Final project: analytical queries and data validation
-- Angela Yu | December 2026
-- Database: abc_foodmart_checkpoint4 | PostgreSQL 18
-- Run each query separately. Queries 9 and 10 are validation procedures.

-- Query 1: Store Sales and Estimated Gross Profitability

SELECT
    st.store_id,
    st.store_name,
    COUNT(DISTINCT s.sale_id) AS total_transactions,
    SUM(si.quantity) AS total_units_sold,
    ROUND(SUM(
        si.quantity * si.unit_price - si.discount_amount
    ), 2) AS net_sales_revenue,
    ROUND(SUM(
        si.quantity * si.unit_cost
    ), 2) AS total_cost_of_goods_sold,
    ROUND(SUM(
        si.quantity * si.unit_price
        - si.discount_amount
        - si.quantity * si.unit_cost
    ), 2) AS estimated_gross_profit,
    ROUND(
        100.0 * SUM(
            si.quantity * si.unit_price
            - si.discount_amount
            - si.quantity * si.unit_cost
        ) / NULLIF(SUM(
            si.quantity * si.unit_price - si.discount_amount
        ), 0), 2
    ) AS gross_profit_margin_pct
FROM abc_foodmart.stores st
JOIN abc_foodmart.sales s
    ON st.store_id = s.store_id
JOIN abc_foodmart.sale_items si
    ON s.sale_id = si.sale_id
GROUP BY st.store_id, st.store_name
ORDER BY net_sales_revenue DESC;

-- Query 2: Monthly Sales Trends and Growth by Store
WITH monthly_sales AS (
 SELECT st.store_id, st.store_name, DATE_TRUNC('month', s.sale_date)::DATE AS sales_month,
 COUNT(DISTINCT s.sale_id) AS total_transactions, SUM(si.quantity) AS total_units_sold,
 ROUND(SUM(si.quantity * si.unit_price - si.discount_amount), 2) AS net_sales_revenue
 FROM abc_foodmart.stores st JOIN abc_foodmart.sales s ON st.store_id = s.store_id
 JOIN abc_foodmart.sale_items si ON s.sale_id = si.sale_id
 GROUP BY st.store_id, st.store_name, DATE_TRUNC('month', s.sale_date)
), sales_comparison AS (
 SELECT *, LAG(net_sales_revenue) OVER (PARTITION BY store_id ORDER BY sales_month) AS previous_month_sales,
 LAG(sales_month) OVER (PARTITION BY store_id ORDER BY sales_month) AS previous_month
 FROM monthly_sales
)
SELECT store_id, store_name, sales_month, total_transactions, total_units_sold,
 net_sales_revenue, previous_month_sales,
 CASE WHEN previous_month = (sales_month - INTERVAL '1 month')::DATE
 THEN ROUND(100.0 * (net_sales_revenue - previous_month_sales) / NULLIF(previous_month_sales, 0), 2)
 END AS monthly_growth_pct
FROM sales_comparison ORDER BY sales_month, store_id;

-- Query 3: Top 10 Best-Selling Products by Store

WITH product_sales AS (
    SELECT
        st.store_id,
        st.store_name,
        p.product_id,
        p.product_name,
        SUM(si.quantity) AS total_units_sold,
        ROUND(SUM(
            si.quantity * si.unit_price
            - si.discount_amount
        ), 2) AS net_sales_revenue
    FROM abc_foodmart.stores st
    JOIN abc_foodmart.sales s
        ON st.store_id = s.store_id
    JOIN abc_foodmart.sale_items si
        ON s.sale_id = si.sale_id
    JOIN abc_foodmart.products p
        ON si.product_id = p.product_id
    GROUP BY
        st.store_id,
        st.store_name,
        p.product_id,
        p.product_name
),
ranked_products AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY store_id
            ORDER BY total_units_sold DESC,
                     net_sales_revenue DESC,
                     product_id
        ) AS product_rank
    FROM product_sales
)
SELECT *
FROM ranked_products
WHERE product_rank <= 10
ORDER BY store_id, product_rank;

-- Query 4: Inventory Risk Analysis by Store
-- Screening thresholds are analytical assumptions, not established policies.
WITH inventory_risk AS (
 SELECT st.store_name, i.product_id, i.quantity_on_hand, i.reorder_level,
 CASE WHEN i.quantity_on_hand = 0 THEN 'Out of Stock'
 WHEN i.quantity_on_hand < i.reorder_level THEN 'Below Reorder'
 WHEN i.quantity_on_hand <= i.reorder_level * 1.5 THEN 'Near Reorder'
 WHEN i.quantity_on_hand > i.reorder_level * 5 THEN 'Potential Excess'
 ELSE 'Adequate Stock' END AS inventory_status
 FROM abc_foodmart.inventory i JOIN abc_foodmart.stores st ON i.store_id = st.store_id
)
SELECT store_name, COUNT(*) AS total_inventory_records,
 COUNT(*) FILTER (WHERE inventory_status = 'Out of Stock') AS out_of_stock,
 COUNT(*) FILTER (WHERE inventory_status = 'Below Reorder') AS below_reorder,
 COUNT(*) FILTER (WHERE inventory_status = 'Near Reorder') AS near_reorder,
 COUNT(*) FILTER (WHERE inventory_status = 'Adequate Stock') AS adequate_stock,
 COUNT(*) FILTER (WHERE inventory_status = 'Potential Excess') AS potential_excess,
 ROUND(100.0 * COUNT(*) FILTER (WHERE inventory_status = 'Potential Excess') / NULLIF(COUNT(*), 0), 2) AS potential_excess_pct
FROM inventory_risk GROUP BY store_name ORDER BY potential_excess_pct DESC;

-- Query 5: Supplier Delivery Performance

SELECT
    sp.supplier_id,
    sp.supplier_name,
    COUNT(d.delivery_id) AS total_deliveries,

    COUNT(*) FILTER (
        WHERE d.delivery_status = 'received'
    ) AS received_deliveries,

    COUNT(*) FILTER (
        WHERE d.delivery_status = 'received'
        AND d.actual_delivery_date <= d.expected_delivery_date
    ) AS on_time_deliveries,

    COUNT(*) FILTER (
        WHERE d.delivery_status = 'received'
        AND d.actual_delivery_date > d.expected_delivery_date
    ) AS late_deliveries,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE d.delivery_status = 'received'
            AND d.actual_delivery_date <= d.expected_delivery_date
        ) / NULLIF(COUNT(*) FILTER (
            WHERE d.delivery_status = 'received'
        ), 0), 2
    ) AS on_time_delivery_pct,

    ROUND(AVG(
        d.actual_delivery_date - d.expected_delivery_date
    ) FILTER (
        WHERE d.delivery_status = 'received'
        AND d.actual_delivery_date > d.expected_delivery_date
    ), 2) AS avg_days_late

FROM abc_foodmart.suppliers sp
LEFT JOIN abc_foodmart.purchase_orders po
    ON sp.supplier_id = po.supplier_id
LEFT JOIN abc_foodmart.deliveries d
    ON po.order_id = d.order_id
GROUP BY
    sp.supplier_id,
    sp.supplier_name
ORDER BY
    on_time_delivery_pct DESC NULLS LAST,
    sp.supplier_id;

-- Query 6: Aisle-Level Product Demand by Store

WITH aisle_sales AS (
    SELECT
        st.store_id,
        st.store_name,
        sl.aisle_number,
        COUNT(DISTINCT si.product_id) AS distinct_products_sold,
        COUNT(DISTINCT s.sale_id) AS total_transactions,
        SUM(si.quantity) AS total_units_sold,
        ROUND(SUM(
            si.quantity * si.unit_price
            - si.discount_amount
        ), 2) AS net_sales_revenue
    FROM abc_foodmart.sales s
    JOIN abc_foodmart.sale_items si
        ON s.sale_id = si.sale_id
    JOIN abc_foodmart.stores st
        ON s.store_id = st.store_id
    JOIN abc_foodmart.inventory i
        ON s.store_id = i.store_id
        AND si.product_id = i.product_id
    JOIN LATERAL (
        SELECT pp.location_id
        FROM abc_foodmart.product_placements pp
        WHERE pp.inventory_id = i.inventory_id
          AND pp.placement_date <= s.sale_date::DATE
          AND (
              pp.removal_date IS NULL
              OR pp.removal_date > s.sale_date::DATE
          )
        ORDER BY pp.placement_date DESC, pp.placement_id
        LIMIT 1
    ) placement ON TRUE
    JOIN abc_foodmart.store_locations sl
        ON placement.location_id = sl.location_id
    GROUP BY
        st.store_id,
        st.store_name,
        sl.aisle_number
)
SELECT *,
    DENSE_RANK() OVER (
        PARTITION BY store_id
        ORDER BY total_units_sold DESC
    ) AS aisle_demand_rank
FROM aisle_sales
ORDER BY store_id, aisle_demand_rank, aisle_number;

-- Query 7: Peak Transaction Periods by Store

WITH transaction_patterns AS (
    SELECT
        st.store_id,
        st.store_name,
        EXTRACT(ISODOW FROM s.sale_date)::INTEGER
            AS day_number,
        TRIM(TO_CHAR(s.sale_date, 'Day'))
            AS day_of_week,
        EXTRACT(HOUR FROM s.sale_date)::INTEGER
            AS transaction_hour,
        COUNT(*) AS total_transactions
    FROM abc_foodmart.sales s
    JOIN abc_foodmart.stores st
        ON s.store_id = st.store_id
    GROUP BY
        st.store_id,
        st.store_name,
        EXTRACT(ISODOW FROM s.sale_date),
        TRIM(TO_CHAR(s.sale_date, 'Day')),
        EXTRACT(HOUR FROM s.sale_date)
)
SELECT *,
    DENSE_RANK() OVER (
        PARTITION BY store_id
        ORDER BY total_transactions DESC
    ) AS peak_period_rank
FROM transaction_patterns
ORDER BY
    store_id,
    peak_period_rank,
    day_number,
    transaction_hour;

-- Query 8: Monthly Operating Contribution by Store
-- Only matching sales and expense months; costs and expenses are synthetic.
WITH monthly_sales AS (
 SELECT s.store_id, DATE_TRUNC('month', s.sale_date)::DATE AS report_month,
 SUM(si.quantity * si.unit_price - si.discount_amount) AS net_sales,
 SUM(si.quantity * si.unit_cost) AS cost_of_goods_sold
 FROM abc_foodmart.sales s JOIN abc_foodmart.sale_items si ON s.sale_id = si.sale_id
 GROUP BY s.store_id, DATE_TRUNC('month', s.sale_date)
), monthly_expenses AS (
 SELECT store_id, DATE_TRUNC('month', expense_date)::DATE AS report_month,
 SUM(amount) AS operating_expenses FROM abc_foodmart.operating_expenses
 GROUP BY store_id, DATE_TRUNC('month', expense_date)
)
SELECT st.store_name, ms.report_month, ROUND(ms.net_sales, 2) AS net_sales,
 ROUND(ms.cost_of_goods_sold, 2) AS cost_of_goods_sold,
 ROUND(ms.net_sales - ms.cost_of_goods_sold, 2) AS gross_profit,
 ROUND(me.operating_expenses, 2) AS operating_expenses,
 ROUND(ms.net_sales - ms.cost_of_goods_sold - me.operating_expenses, 2) AS estimated_operating_contribution,
 ROUND(100.0 * (ms.net_sales - ms.cost_of_goods_sold - me.operating_expenses) / NULLIF(ms.net_sales, 0), 2) AS operating_contribution_pct
FROM monthly_sales ms JOIN monthly_expenses me ON ms.store_id = me.store_id AND ms.report_month = me.report_month
JOIN abc_foodmart.stores st ON ms.store_id = st.store_id
ORDER BY ms.report_month, st.store_name;

-- Query 9: Inventory Balance Reconciliation

WITH movement_totals AS (
    SELECT
        inventory_id,
        SUM(quantity_change) AS calculated_balance
    FROM abc_foodmart.inventory_movements
    GROUP BY inventory_id
)
SELECT
    st.store_id,
    st.store_name,
    COUNT(i.inventory_id) AS total_inventory_records,

    SUM(i.quantity_on_hand) AS recorded_inventory,

    SUM(COALESCE(mt.calculated_balance, 0))
        AS calculated_inventory,

    SUM(
        i.quantity_on_hand
        - COALESCE(mt.calculated_balance, 0)
    ) AS balance_difference,

    COUNT(*) FILTER (
        WHERE i.quantity_on_hand
            <> COALESCE(mt.calculated_balance, 0)
    ) AS mismatched_records,

    CASE
        WHEN COUNT(*) FILTER (
            WHERE i.quantity_on_hand
                <> COALESCE(mt.calculated_balance, 0)
        ) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status

FROM abc_foodmart.inventory i
JOIN abc_foodmart.stores st
    ON i.store_id = st.store_id
LEFT JOIN movement_totals mt
    ON i.inventory_id = mt.inventory_id
GROUP BY
    st.store_id,
    st.store_name
ORDER BY st.store_id;

-- Query 10: Sales Data Reconciliation

WITH sales_totals AS (
    SELECT
        s.store_id,
        COUNT(DISTINCT s.sale_id) AS total_transactions,
        COUNT(si.sale_item_id) AS total_sale_items,
        SUM(si.quantity) AS total_units_sold,
        SUM(
            si.quantity * si.unit_price
            - si.discount_amount
        ) AS net_sales_revenue
    FROM abc_foodmart.sales s
    JOIN abc_foodmart.sale_items si
        ON s.sale_id = si.sale_id
    GROUP BY s.store_id
),
movement_totals AS (
    SELECT
        i.store_id,
        -SUM(im.quantity_change) AS inventory_units_sold
    FROM abc_foodmart.inventory_movements im
    JOIN abc_foodmart.inventory i
        ON im.inventory_id = i.inventory_id
    WHERE im.movement_type = 'sale'
    GROUP BY i.store_id
)
SELECT
    st.store_id,
    st.store_name,
    COALESCE(s.total_transactions, 0)
        AS total_transactions,
    COALESCE(s.total_sale_items, 0)
        AS total_sale_items,
    COALESCE(s.total_units_sold, 0)
        AS total_units_sold,
    COALESCE(m.inventory_units_sold, 0)
        AS inventory_units_sold,
    COALESCE(s.total_units_sold, 0)
        - COALESCE(m.inventory_units_sold, 0)
        AS quantity_difference,
    ROUND(COALESCE(s.net_sales_revenue, 0), 2)
        AS net_sales_revenue,
    CASE
        WHEN COALESCE(s.total_units_sold, 0)
            = COALESCE(m.inventory_units_sold, 0)
        THEN 'PASS'
        ELSE 'FAIL'
    END AS reconciliation_status
FROM abc_foodmart.stores st
LEFT JOIN sales_totals s
    ON st.store_id = s.store_id
LEFT JOIN movement_totals m
    ON st.store_id = m.store_id
ORDER BY st.store_id;

-- Query 11: Market Basket Analysis
WITH basket_products AS (
 SELECT DISTINCT sale_id, product_id FROM abc_foodmart.sale_items
), product_pairs AS (
 SELECT a.product_id AS product_a, b.product_id AS product_b, COUNT(*) AS times_purchased_together
 FROM basket_products a JOIN basket_products b ON a.sale_id = b.sale_id AND a.product_id < b.product_id
 GROUP BY a.product_id, b.product_id HAVING COUNT(*) >= 5
), total_baskets AS (
 SELECT COUNT(DISTINCT sale_id) AS basket_count FROM basket_products
)
SELECT p1.product_name AS first_product, p2.product_name AS second_product,
 pp.times_purchased_together,
 ROUND(100.0 * pp.times_purchased_together / NULLIF(tb.basket_count, 0), 3) AS basket_support_pct
FROM product_pairs pp JOIN abc_foodmart.products p1 ON pp.product_a = p1.product_id
JOIN abc_foodmart.products p2 ON pp.product_b = p2.product_id
CROSS JOIN total_baskets tb
ORDER BY pp.times_purchased_together DESC, pp.product_a, pp.product_b LIMIT 20;

-- Query 12: Category Profitability Analysis
-- Gross profit and margins are estimates based on synthetic costs.
WITH category_performance AS (
 SELECT pc.category_id, pc.category_name, COUNT(DISTINCT p.product_id) AS products_sold,
 COUNT(DISTINCT si.sale_id) AS total_transactions, SUM(si.quantity) AS total_units_sold,
 SUM(si.quantity * si.unit_price - si.discount_amount) AS net_sales,
 SUM(si.quantity * si.unit_cost) AS cost_of_goods_sold
 FROM abc_foodmart.product_categories pc JOIN abc_foodmart.products p ON pc.category_id = p.category_id
 JOIN abc_foodmart.sale_items si ON p.product_id = si.product_id
 GROUP BY pc.category_id, pc.category_name
)
SELECT DENSE_RANK() OVER (ORDER BY net_sales - cost_of_goods_sold DESC) AS profitability_rank,
 category_name, products_sold, total_transactions, total_units_sold,
 ROUND(net_sales, 2) AS net_sales, ROUND(cost_of_goods_sold, 2) AS cost_of_goods_sold,
 ROUND(net_sales - cost_of_goods_sold, 2) AS gross_profit,
 ROUND(100.0 * (net_sales - cost_of_goods_sold) / NULLIF(net_sales, 0), 2) AS gross_margin_pct,
 ROUND(100.0 * net_sales / NULLIF(SUM(net_sales) OVER (), 0), 2) AS revenue_share_pct
FROM category_performance ORDER BY profitability_rank, category_name;
