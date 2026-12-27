Use zippto_night_owl;


-- Q1. Delivered orders after cleaning (all 16 weeks)
Select COUNT(*) AS q1_delivered_orders_all_16_weeks
From clean_orders;

-- Q2. Net GMV (GMV minus refunds) by city since launch, ranked
Select 
    RANK() OVER (ORDER BY SUM(net_gmv) DESC) AS city_rank,
    city,
    ROUND(SUM(gmv), 2) AS gross_gmv,
    ROUND(SUM(refunded_gmv), 2) AS refunded_gmv,
    ROUND(SUM(net_gmv), 2) AS q2_net_gmv
From clean_orders
WHERE since_launch = 'True'
GROUP BY city
ORDER BY q2_net_gmv DESC;

-- Q3. Share of orders since launch that are night orders (%)
Select 
    COUNT(*) AS total_orders_since_launch,
    SUM(CASE WHEN is_night = 'True' THEN 1 ELSE 0 END) AS night_orders_since_launch,
    ROUND(100.0 * SUM(CASE WHEN is_night = 'True' THEN 1 ELSE 0 END) / COUNT(*), 2) AS q3_night_order_share_pct
From clean_orders
WHERE since_launch = 'True';

-- Q4 & Q5 & Q9. AOV (GMV), On-Time %, and Refund Rate % for Night vs Day since launch
Select 
    CASE WHEN is_night = 'True' THEN 'Night (00:00-04:00)' ELSE 'Day (04:00-24:00)' END AS time_band,
    COUNT(*) AS orders,
    ROUND(AVG(gmv), 2) AS q4_avg_order_value_gmv,
    ROUND(100.0 * SUM(CASE WHEN is_on_time = 'True' THEN 1 ELSE 0 END) / COUNT(*), 2) AS q5_on_time_pct,
    ROUND(100.0 * SUM(refunded_gmv) / SUM(gmv), 2) AS q9_refund_rate_pct
From clean_orders
WHERE since_launch = 'True'
GROUP BY is_night;

-- Q6. Contribution margin per order for Night vs Day since launch (including zero-order store-nights)
WITH order_totals AS (
    SELECT 
        is_night,
        COUNT(*) AS total_orders,
        SUM(order_contribution_before_store) AS contrib_before_store
    FROM clean_orders
    WHERE since_launch = 'True'
    GROUP BY is_night
),
fixed_store_cost AS (
    SELECT SUM(night_store_cost) AS total_night_store_cost
    FROM store_nights
)
SELECT 
    CASE WHEN o.is_night = 'True' THEN 'Night (00:00-04:00)' ELSE 'Day (04:00-24:00)' END AS time_band,
    o.total_orders,
    ROUND(o.contrib_before_store, 2) AS contrib_before_store,
    CASE WHEN o.is_night = 'True' THEN f.total_night_store_cost ELSE 0 END AS fixed_night_store_cost,
    ROUND(
        (o.contrib_before_store - CASE WHEN o.is_night = 'True' THEN f.total_night_store_cost ELSE 0 END) / o.total_orders,
        2
    ) AS q6_contribution_margin_per_order
FROM order_totals o
CROSS JOIN fixed_store_cost f;

-- Q7. City with the most negative contribution margin per night order since launch
WITH city_night_orders AS (
    SELECT 
        city,
        COUNT(*) AS night_orders,
        SUM(order_contribution_before_store) AS contrib_before_store
    FROM clean_orders
    WHERE since_launch = 'True' AND is_night = 'True'
    GROUP BY city
),
city_store_costs AS (
    SELECT 
        city,
        SUM(night_store_cost) AS city_night_store_cost
    FROM store_nights
    GROUP BY city
)
SELECT 
    o.city,
    o.night_orders,
    ROUND(o.contrib_before_store, 2) AS contrib_before_store,
    s.city_night_store_cost,
    ROUND((o.contrib_before_store - s.city_night_store_cost) / o.night_orders, 2) AS q7_margin_per_night_order
FROM city_night_orders o
JOIN city_store_costs s ON o.city = s.city
ORDER BY q7_margin_per_night_order ASC;

-- Q8. Night repeat rate (% of night customers since launch with 2+ night orders)
WITH customer_night_counts AS (
    SELECT 
        customer_id,
        COUNT(*) AS night_order_count
    FROM clean_orders
    WHERE since_launch = 'True' AND is_night = 'True'
    GROUP BY customer_id
)
SELECT 
    COUNT(*) AS total_night_customers,
    SUM(CASE WHEN night_order_count >= 2 THEN 1 ELSE 0 END) AS repeat_night_customers,
    ROUND(100.0 * SUM(CASE WHEN night_order_count >= 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS q8_night_repeat_rate_pct
FROM customer_night_counts;

-- Q12. Experiment: Night orders per assigned user in free_delivery vs control since launch & % lift
WITH user_night_orders AS (
    SELECT 
        e.experiment_group,
        e.customer_id,
        COUNT(o.order_id) AS night_orders
    FROM experiment_assignment e
    LEFT JOIN clean_orders o 
        ON e.customer_id = o.customer_id 
        AND o.since_launch = 'True' 
        AND o.is_night = 'True'
    GROUP BY e.experiment_group, e.customer_id
),
group_summary AS (
    SELECT 
        experiment_group,
        COUNT(*) AS assigned_users,
        SUM(night_orders) AS total_night_orders,
        AVG(night_orders) AS orders_per_assigned_user
    FROM user_night_orders
    GROUP BY experiment_group
)
SELECT 
    experiment_group,
    assigned_users,
    total_night_orders,
    ROUND(orders_per_assigned_user, 4) AS q12_night_orders_per_user,
    ROUND(
        100.0 * (orders_per_assigned_user - FIRST_VALUE(orders_per_assigned_user) OVER (ORDER BY experiment_group ASC))
        / FIRST_VALUE(orders_per_assigned_user) OVER (ORDER BY experiment_group ASC),
        2
    ) AS pct_lift_vs_control
FROM group_summary;


-- Q10. How many duplicate order rows did you remove?
Select
    row_count AS q10_duplicate_order_rows_removed
From data_cleaning_audit
WHERE step_id = 2;

-- Q11. How many raw rows have timestamps stamped in UTC?
Select 
    row_count AS q11_raw_rows_stamped_in_utc
From data_cleaning_audit
WHERE step_id = 1;


