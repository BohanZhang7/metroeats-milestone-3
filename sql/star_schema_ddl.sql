-- MetroEats reference DDL for an empty DuckDB schema.

-- Run separately from dbt, which builds its own tables with CTAS.

CREATE TABLE dim_date (
    date_key INTEGER PRIMARY KEY,
    calendar_date DATE NOT NULL,
    calendar_year INTEGER NOT NULL,
    quarter_number INTEGER NOT NULL,
    month_number INTEGER NOT NULL,
    month_name VARCHAR NOT NULL,
    weekday_name VARCHAR NOT NULL,
    is_weekend BOOLEAN NOT NULL,
    UNIQUE (calendar_date)
);

CREATE TABLE dim_customer (
    customer_key VARCHAR PRIMARY KEY,
    customer_id BIGINT,
    city VARCHAR NOT NULL,
    state VARCHAR NOT NULL,
    zip VARCHAR,
    loyalty_tier VARCHAR NOT NULL,
    signup_date DATE,
    signup_year INTEGER,
    effective_at TIMESTAMPTZ,
    expiration_at TIMESTAMPTZ,
    is_current BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE (customer_id, effective_at),
    CHECK (customer_key = 'customer:unknown' OR (customer_id IS NOT NULL AND effective_at IS NOT NULL AND is_current = (expiration_at IS NULL) AND (expiration_at IS NULL OR expiration_at > effective_at)))
);

CREATE TABLE dim_restaurant (
    restaurant_key VARCHAR PRIMARY KEY,
    restaurant_id BIGINT NOT NULL,
    restaurant_name VARCHAR NOT NULL,
    cuisine VARCHAR NOT NULL,
    city VARCHAR NOT NULL,
    state VARCHAR NOT NULL,
    zip VARCHAR NOT NULL,
    commission_rate DECIMAL(8,4) NOT NULL,
    is_active BOOLEAN NOT NULL,
    UNIQUE (restaurant_id)
);

CREATE TABLE dim_menu_item (
    item_key VARCHAR PRIMARY KEY,
    item_id BIGINT NOT NULL,
    catalog_restaurant_id BIGINT NOT NULL,
    item_name VARCHAR NOT NULL,
    item_category VARCHAR NOT NULL,
    base_price DECIMAL(18,2) NOT NULL,
    price_band VARCHAR NOT NULL,
    UNIQUE (item_id)
);

CREATE TABLE fct_order_lines (
    order_line_key VARCHAR PRIMARY KEY,
    order_id BIGINT NOT NULL,
    source_row BIGINT NOT NULL,
    source_customer_id BIGINT NOT NULL,
    order_datetime TIMESTAMP NOT NULL,
    date_key INTEGER NOT NULL REFERENCES dim_date(date_key),
    restaurant_key VARCHAR NOT NULL REFERENCES dim_restaurant(restaurant_key),
    item_key VARCHAR NOT NULL REFERENCES dim_menu_item(item_key),
    customer_key VARCHAR NOT NULL REFERENCES dim_customer(customer_key),
    payment_method VARCHAR NOT NULL,
    order_status VARCHAR NOT NULL,
    unit_price DECIMAL(18,2) NOT NULL,
    quantity INTEGER NOT NULL,
    gross_amount DECIMAL(18,2) NOT NULL,
    source_discount DECIMAL(18,2),
    quantity_review_flag BOOLEAN NOT NULL,
    UNIQUE (source_row),
    CHECK (order_status IN ('delivered', 'cancelled')),
    CHECK (quantity > 0 AND gross_amount = quantity * unit_price)
);
