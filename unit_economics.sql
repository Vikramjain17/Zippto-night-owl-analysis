USE zippto_night_owl;

-- M2a: Unit Economics Waterfall by Hour Band (Post-Launch: >= 2026-09-28)

WITH banded_orders AS (
    SELECT 
        CASE 
            WHEN order_hour BETWEEN 0 AND 3 THEN '1. Night (00:00-03:59)'
            WHEN order_hour BETWEEN 4 AND 5 THEN '2. Early Morning (04:00-05:59)'
            WHEN order_hour BETWEEN 6 AND 21 THEN '3. Daytime (06:00-21:59)'
            ELSE '4. Late Evening (22:00-23:59)'
        END AS hour_band,
        gmv,
        discount,
        delivery_fee,
        net_revenue,
        rider_cost_per_order,
        packaging_cost,
        order_contribution_before_store
    FROM clean_orders
    WHERE since_launch = 'True'
),
band_agg AS (
    SELECT 
        hour_band,
        COUNT(*) AS orders,
        AVG(gmv) AS avg_gmv,
        AVG(discount) AS avg_discount,
        AVG(gmv - discount) AS avg_net_gmv_after_disc,
        AVG(delivery_fee) AS avg_delivery_fee,
        AVG(net_revenue) AS avg_net_revenue,
        AVG(rider_cost_per_order) AS avg_rider_cost,
        AVG(packaging_cost) AS avg_packaging_cost,
        AVG(order_contribution_before_store) AS variable_margin_per_order,
        SUM(order_contribution_before_store) AS total_variable_margin
    FROM banded_orders
    GROUP BY hour_band
),
fixed_night_cost AS (
    SELECT SUM(night_store_cost) AS total_store_cost
    FROM store_nights
)
SELECT 
    b.hour_band,
    b.orders,
    ROUND(b.avg_gmv, 2) AS gmv_per_order,
    ROUND(b.avg_discount, 2) AS discount_per_order,
    ROUND(b.avg_net_gmv_after_disc, 2) AS post_disc_gmv_per_order,
    ROUND(b.avg_delivery_fee, 2) AS delivery_fee_per_order,
    ROUND(b.avg_net_revenue, 2) AS net_revenue_per_order,
    ROUND(b.avg_rider_cost, 2) AS rider_cost_per_order,
    ROUND(b.avg_packaging_cost, 2) AS packaging_per_order,
    ROUND(b.variable_margin_per_order, 2) AS margin_before_store_cost,
    ROUND(
        CASE WHEN b.hour_band = '1. Night (00:00-03:59)' THEN f.total_store_cost / b.orders ELSE 0 END,
        2
    ) AS night_store_cost_per_order,
    ROUND(
        b.variable_margin_per_order - CASE WHEN b.hour_band = '1. Night (00:00-03:59)' THEN f.total_store_cost / b.orders ELSE 0 END,
        2
    ) AS net_contribution_margin_per_order
FROM band_agg b
CROSS JOIN fixed_night_cost f
ORDER BY b.hour_band;


-- M2b: Unit Economics Waterfall by City & Hour Band (Post-Launch)

WITH city_band_orders AS (
    SELECT 
        city,
        CASE 
            WHEN order_hour BETWEEN 0 AND 3 THEN '1. Night (00:00-03:59)'
            WHEN order_hour BETWEEN 4 AND 5 THEN '2. Early Morning (04:00-05:59)'
            WHEN order_hour BETWEEN 6 AND 21 THEN '3. Daytime (06:00-21:59)'
            ELSE '4. Late Evening (22:00-23:59)'
        END AS hour_band,
        COUNT(*) AS orders,
        AVG(gmv) AS avg_gmv,
        AVG(discount) AS avg_discount,
        AVG(delivery_fee) AS avg_delivery_fee,
        AVG(net_revenue) AS avg_net_revenue,
        AVG(rider_cost_per_order) AS avg_rider_cost,
        AVG(packaging_cost) AS avg_packaging_cost,
        AVG(order_contribution_before_store) AS variable_margin_per_order,
        SUM(order_contribution_before_store) AS total_variable_margin
    FROM clean_orders
    WHERE since_launch = 'True'
    GROUP BY city, hour_band
),
city_store_cost AS (
    SELECT city, SUM(night_store_cost) AS city_fixed_store_cost
    FROM store_nights
    GROUP BY city
)
SELECT 
    o.city,
    o.hour_band,
    o.orders,
    ROUND(o.avg_gmv, 2) AS gmv_per_order,
    ROUND(o.avg_discount, 2) AS discount_per_order,
    ROUND(o.avg_delivery_fee, 2) AS delivery_fee_per_order,
    ROUND(o.avg_net_revenue, 2) AS net_revenue_per_order,
    ROUND(o.avg_rider_cost, 2) AS rider_cost_per_order,
    ROUND(o.avg_packaging_cost, 2) AS packaging_per_order,
    ROUND(o.variable_margin_per_order, 2) AS margin_before_store_cost,
    ROUND(
        CASE WHEN o.hour_band = '1. Night (00:00-03:59)' THEN s.city_fixed_store_cost / o.orders ELSE 0 END,
        2
    ) AS night_store_cost_per_order,
    ROUND(
        o.variable_margin_per_order - CASE WHEN o.hour_band = '1. Night (00:00-03:59)' THEN s.city_fixed_store_cost / o.orders ELSE 0 END,
        2
    ) AS net_contribution_margin_per_order
FROM city_band_orders o
JOIN city_store_cost s ON o.city = s.city
ORDER BY o.city, o.hour_band;


-- M2c: Night Order Economics by City & Experiment Group (Control vs Free Delivery)

SELECT 
    o.city,
    e.experiment_group,
    COUNT(*) AS night_orders,
    ROUND(AVG(o.gmv), 2) AS avg_gmv,
    ROUND(AVG(o.discount), 2) AS avg_discount,
    ROUND(AVG(o.delivery_fee), 2) AS avg_delivery_fee,
    ROUND(AVG(o.net_revenue), 2) AS avg_net_revenue,
    ROUND(AVG(o.order_contribution_before_store), 2) AS variable_margin_per_order
FROM clean_orders o
JOIN experiment_assignment e ON o.customer_id = e.customer_id
WHERE o.since_launch = 'True' AND o.is_night = 'True'
GROUP BY o.city, e.experiment_group
ORDER BY o.city, e.experiment_group;
