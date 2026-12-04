USE olist_ecommerce;

-- ============================================================================
-- 1. DATA VALIDATION: Row Counts Across Loaded Tables
-- ============================================================================
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM olist_customers_dataset
UNION ALL SELECT 'sellers', COUNT(*) FROM olist_sellers_dataset
UNION ALL SELECT 'translation', COUNT(*) FROM product_category_name_translation
UNION ALL SELECT 'products', COUNT(*) FROM olist_products_dataset
UNION ALL SELECT 'orders', COUNT(*) FROM olist_orders_dataset
UNION ALL SELECT 'order_items', COUNT(*) FROM olist_order_items_dataset
UNION ALL SELECT 'payments', COUNT(*) FROM olist_order_payments_dataset;


-- ============================================================================
-- 2. EXECUTIVE SALES KPI SUMMARY: Total Orders, Unique Customers & Revenue
-- ============================================================================
SELECT 
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    ROUND(SUM(oi.price), 2) AS total_product_revenue,
    ROUND(SUM(oi.freight_value), 2) AS total_freight_revenue,
    ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS average_order_value
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';


-- ============================================================================
-- 3. TOP-SELLING PRODUCT CATEGORIES (Multi-Table JOIN - Top 10 Categories)
-- ============================================================================
SELECT 
    COALESCE(t.product_category_name_english, p.product_category_name, 'Uncategorized') AS category,
    COUNT(DISTINCT oi.order_id) AS order_count,
    COUNT(oi.order_item_id) AS units_sold,
    ROUND(SUM(oi.price), 2) AS total_revenue,
    ROUND(AVG(oi.price), 2) AS avg_unit_price
FROM olist_order_items_dataset oi
JOIN olist_orders_dataset o ON oi.order_id = o.order_id
JOIN olist_products_dataset p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t 
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY total_revenue DESC
LIMIT 10;


-- ============================================================================
-- 4. TOP 15 HIGHEST-GROSSING PRODUCTS (JOIN + Aggregations)
-- ============================================================================
SELECT 
    oi.product_id,
    COALESCE(t.product_category_name_english, p.product_category_name, 'Uncategorized') AS category,
    COUNT(oi.order_item_id) AS units_sold,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM olist_order_items_dataset oi
JOIN olist_orders_dataset o ON oi.order_id = o.order_id
JOIN olist_products_dataset p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t 
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY oi.product_id, category
ORDER BY total_revenue DESC
LIMIT 15;


-- ============================================================================
-- 5. MONTHLY REVENUE TREND & MONTH-OVER-MONTH (MoM) GROWTH RATE (CTE + LAG)
-- ============================================================================
WITH monthly_sales AS (
    SELECT 
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
        COUNT(DISTINCT o.order_id) AS order_count,
        ROUND(SUM(oi.price), 2) AS monthly_revenue
    FROM olist_orders_dataset o
    JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY order_month
)
SELECT 
    order_month,
    order_count,
    monthly_revenue,
    LAG(monthly_revenue) OVER (ORDER BY order_month) AS previous_month_revenue,
    ROUND(
        (monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY order_month)) 
        / LAG(monthly_revenue) OVER (ORDER BY order_month) * 100, 2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY order_month;


-- ============================================================================
-- 6. TOP 3 BEST-SELLING PRODUCTS PER CATEGORY (CTE + ROW_NUMBER)
-- ============================================================================
WITH product_revenue AS (
    SELECT 
        COALESCE(t.product_category_name_english, p.product_category_name) AS category,
        oi.product_id,
        COUNT(oi.order_item_id) AS units_sold,
        ROUND(SUM(oi.price), 2) AS total_revenue
    FROM olist_order_items_dataset oi
    JOIN olist_orders_dataset o ON oi.order_id = o.order_id
    JOIN olist_products_dataset p ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation t 
        ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
      AND p.product_category_name IS NOT NULL
    GROUP BY category, oi.product_id
),
ranked_products AS (
    SELECT 
        category,
        product_id,
        units_sold,
        total_revenue,
        ROW_NUMBER() OVER (PARTITION BY category ORDER BY total_revenue DESC) AS category_rank
    FROM product_revenue
)
SELECT 
    category,
    category_rank,
    product_id,
    units_sold,
    total_revenue
FROM ranked_products
WHERE category_rank <= 3
ORDER BY category, category_rank;


-- ============================================================================
-- 7. TOP 3 HIGHEST-GROSSING SELLERS BY STATE (ROW_NUMBER + JOIN)
-- ============================================================================
WITH seller_performance AS (
    SELECT 
        s.seller_state AS state,
        s.seller_id,
        COUNT(DISTINCT oi.order_id) AS order_count,
        ROUND(SUM(oi.price), 2) AS total_revenue
    FROM olist_order_items_dataset oi
    JOIN olist_orders_dataset o ON oi.order_id = o.order_id
    JOIN olist_sellers_dataset s ON oi.seller_id = s.seller_id
    WHERE o.order_status = 'delivered'
    GROUP BY s.seller_state, s.seller_id
),
state_ranking AS (
    SELECT 
        state,
        seller_id,
        order_count,
        total_revenue,
        ROW_NUMBER() OVER (PARTITION BY state ORDER BY total_revenue DESC) AS seller_rank
    FROM seller_performance
)
SELECT *
FROM state_ranking
WHERE seller_rank <= 3
ORDER BY state, seller_rank;


-- ============================================================================
-- 8. CUSTOMER RETENTION: One-Time vs. Repeat Buyers (CTE + Window Share)
-- ============================================================================
WITH customer_orders AS (
    SELECT 
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        ROUND(SUM(oi.price), 2) AS total_spend
    FROM olist_customers_dataset c
    JOIN olist_orders_dataset o ON c.customer_id = o.customer_id
    JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT 
    CASE 
        WHEN order_count = 1 THEN 'One-Time Customer'
        ELSE 'Repeat Customer (2+ Orders)'
    END AS customer_segment,
    COUNT(*) AS customer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS customer_share_pct,
    ROUND(AVG(total_spend), 2) AS avg_customer_ltv
FROM customer_orders
GROUP BY customer_segment;


-- ============================================================================
-- 9. TOP 10 HIGHEST-SPENDING CUSTOMERS (Customer Lifetime Value)
-- ============================================================================
SELECT 
    c.customer_unique_id,
    c.customer_city AS city,
    c.customer_state AS state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_spend
FROM olist_customers_dataset c
JOIN olist_orders_dataset o ON c.customer_id = o.customer_id
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id, c.customer_city, c.customer_state
ORDER BY total_spend DESC
LIMIT 10;


-- ============================================================================
-- 10. PAYMENT METHOD BREAKDOWN & INSTALLMENT BEHAVIOR
-- ============================================================================
SELECT 
    p.payment_type AS payment_method,
    COUNT(DISTINCT p.order_id) AS transaction_count,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value,
    ROUND(AVG(p.payment_value), 2) AS avg_payment_value,
    ROUND(AVG(p.payment_installments), 1) AS avg_installments
FROM olist_order_payments_dataset p
JOIN olist_orders_dataset o ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY total_payment_value DESC;


-- ============================================================================
-- 11. REGIONAL SALES & FREIGHT-TO-REVENUE RATIO BY CUSTOMER STATE
-- ============================================================================
SELECT 
    c.customer_state AS customer_state,
    COUNT(DISTINCT o.order_id) AS order_count,
    ROUND(SUM(oi.price), 2) AS product_revenue,
    ROUND(SUM(oi.freight_value), 2) AS freight_total,
    ROUND(SUM(oi.freight_value) / SUM(oi.price) * 100, 2) AS freight_to_revenue_pct
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY product_revenue DESC;


-- ============================================================================
-- 12. DELIVERY LOGISTICS PERFORMANCE: Estimated vs. Actual Lead Time (DATEDIFF)
-- ============================================================================
SELECT 
    c.customer_state AS state,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS avg_delivery_days,
    ROUND(AVG(DATEDIFF(o.order_estimated_delivery_date, o.order_delivered_customer_date)), 1) AS avg_days_ahead_of_estimate,
    SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) AS late_deliveries
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING delivered_orders >= 500
ORDER BY avg_delivery_days DESC;
