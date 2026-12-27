Create Database zippto_night_owl;
Use zippto_night_owl;

Create Table clean_orders (
    order_id VARCHAR(20) PRIMARY KEY,
    customer_id VARCHAR(20),
    store_id VARCHAR(20),
    rider_id VARCHAR(20),
    city VARCHAR(30),
    created_at VARCHAR(30),
    source_system VARCHAR(20),
    status VARCHAR(20),
    gmv DECIMAL(10, 2),
    discount DECIMAL(10, 2),
    delivery_fee DECIMAL(10, 2),
    promo_code VARCHAR(30),
    promised_minutes INT,
    delivered_minutes INT,
    is_test VARCHAR(10),
    created_at_ist DATETIME,
    refunded_gmv DECIMAL(10, 2),
    net_gmv DECIMAL(10, 2),
    order_date DATE,
    order_hour INT,
    is_night VARCHAR(10),
    since_launch VARCHAR(10),
    is_on_time VARCHAR(10),
    rider_cost_per_order DECIMAL(10, 2),
    packaging_cost DECIMAL(10, 2),
    net_revenue DECIMAL(12, 4),
    order_contribution_before_store DECIMAL(12, 4)
);

Create Table store_nights (
    store_id VARCHAR(20),
    city VARCHAR(30),
    order_date DATE,
    night_store_cost DECIMAL(10, 2),
    PRIMARY KEY (store_id, order_date)
);

Create Table customers (
    customer_id VARCHAR(20) PRIMARY KEY,
    city VARCHAR(30),
    signup_date DATE
);

Create Table stores (
    store_id VARCHAR(20) PRIMARY KEY,
    city VARCHAR(30),
    night_enabled VARCHAR(10)
);

Create Table experiment_assignment (
    customer_id VARCHAR(20) PRIMARY KEY,
    experiment_group VARCHAR(30),
    assigned_at DATE
);


SET GLOBAL local_infile = 1;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/clean_orders.csv'
INTO TABLE clean_orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/store_nights.csv'
INTO TABLE store_nights
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/customers.csv'
INTO TABLE customers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/stores.csv'
INTO TABLE stores
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA INFILE 'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/experiment_assignment.csv'
INTO TABLE experiment_assignment
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SELECT 'clean_orders' AS table_name, COUNT(*) AS row_count FROM clean_orders
UNION ALL SELECT 'store_nights', COUNT(*) FROM store_nights
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'stores', COUNT(*) FROM stores
UNION ALL SELECT 'experiment_assignment', COUNT(*) FROM experiment_assignment;


Create Table data_cleaning_audit (
    step_id INT PRIMARY KEY,
    step_name VARCHAR(100),
    row_count INT
);

Insert Into data_cleaning_audit (step_id, step_name, row_count) Values
(0, 'Raw orders rows', 340249),
(1, 'Raw rows stamped in UTC (Q11)', 102224),
(2, 'Duplicate order rows removed (Q10)', 3702),
(3, 'Rows after deduplication', 336547),
(4, 'Test orders removed (is_test=True)', 900),
(5, 'Rows after removing test orders', 335647),
(6, 'Refund rows (-R) aggregated', 10005),
(7, 'Cancelled orders removed', 8661),
(8, 'Final cleaned DELIVERED orders (Q1)', 316981);
