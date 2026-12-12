CREATE SCHEMA abc_foodmart;
SET search_path TO abc_foodmart;

-- Store and Employee Management

CREATE TABLE stores (
    store_id        integer,
    store_name      varchar(100) NOT NULL,
    street_address  varchar(255) NOT NULL,
    city            varchar(100) NOT NULL,
    state           char(2) NOT NULL,
    zip_code        varchar(10) NOT NULL,
    phone           varchar(20),
    opening_date    date,
    opening_time    time,
    closing_time    time,
    PRIMARY KEY (store_id)
);

CREATE TABLE employees (
    employee_id        integer,
    store_id           integer NOT NULL,
    first_name         varchar(50) NOT NULL,
    last_name          varchar(50) NOT NULL,
    job_title          varchar(100) NOT NULL,
    hire_date          date NOT NULL,
    hourly_rate        numeric(10,2),
    employment_status  varchar(20) NOT NULL,
    PRIMARY KEY (employee_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    CHECK (hourly_rate >= 0),
    CHECK (employment_status IN ('active', 'on_leave', 'terminated'))
);

CREATE TABLE employee_shifts (
    shift_id      integer,
    employee_id   integer NOT NULL,
    store_id      integer NOT NULL,
    shift_start   timestamp NOT NULL,
    shift_end     timestamp NOT NULL,
    shift_status  varchar(20) NOT NULL,
    PRIMARY KEY (shift_id),
    FOREIGN KEY (employee_id) REFERENCES employees (employee_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    CHECK (shift_end > shift_start),
    CHECK (shift_status IN ('scheduled', 'completed', 'cancelled', 'no_show'))
);

-- Product and Inventory Management

CREATE TABLE product_categories (
    category_id    integer,
    category_name  varchar(100) NOT NULL UNIQUE,
    description    text,
    PRIMARY KEY (category_id)
);

CREATE TABLE products (
    product_id       integer,
    category_id      integer NOT NULL,
    sku              varchar(50) NOT NULL UNIQUE,
    product_name     varchar(150) NOT NULL,
    description      text,
    unit_of_measure  varchar(30) NOT NULL,
    retail_price     numeric(10,2) NOT NULL,
    PRIMARY KEY (product_id),
    FOREIGN KEY (category_id) REFERENCES product_categories (category_id),
    CHECK (retail_price >= 0)
);

CREATE TABLE store_locations (
    location_id   integer,
    store_id      integer NOT NULL,
    aisle_number  varchar(20) NOT NULL,
    shelf_number  varchar(20) NOT NULL,
    section_name  varchar(100),
    PRIMARY KEY (location_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id)
);

CREATE TABLE inventory (
    inventory_id      integer,
    store_id          integer NOT NULL,
    product_id        integer NOT NULL,
    quantity_on_hand  numeric(12,3) NOT NULL DEFAULT 0,
    reorder_level     numeric(12,3) NOT NULL,
    last_updated      timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (inventory_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    FOREIGN KEY (product_id) REFERENCES products (product_id),
    CHECK (quantity_on_hand >= 0),
    CHECK (reorder_level >= 0)
);

-- removal_date being NULL means the product is still on the shelf
CREATE TABLE product_placements (
    placement_id    integer,
    inventory_id    integer NOT NULL,
    location_id     integer NOT NULL,
    placement_date  date NOT NULL,
    removal_date    date,
    PRIMARY KEY (placement_id),
    FOREIGN KEY (inventory_id) REFERENCES inventory (inventory_id),
    FOREIGN KEY (location_id) REFERENCES store_locations (location_id),
    CHECK (removal_date IS NULL OR removal_date >= placement_date)
);

CREATE TABLE inventory_movements (
    movement_id      integer,
    inventory_id     integer NOT NULL,
    movement_type    varchar(30) NOT NULL,
    quantity_change  numeric(12,3) NOT NULL,
    movement_date    timestamp NOT NULL,
    notes            text,
    PRIMARY KEY (movement_id),
    FOREIGN KEY (inventory_id) REFERENCES inventory (inventory_id),
    CHECK (quantity_change <> 0),
    CHECK (movement_type IN ('opening', 'replenishment', 'sale', 'transfer_in',
                             'transfer_out', 'spoilage', 'adjustment'))
);

-- Supplier and Delivery Management

CREATE TABLE suppliers (
    supplier_id      integer,
    supplier_name    varchar(150) NOT NULL,
    contact_name     varchar(100),
    email            varchar(150),
    phone            varchar(20),
    address          varchar(255),
    supplier_status  varchar(20) NOT NULL,
    PRIMARY KEY (supplier_id),
    CHECK (supplier_status IN ('active', 'inactive', 'suspended'))
);

CREATE TABLE supplier_products (
    supplier_product_id  integer,
    supplier_id          integer NOT NULL,
    product_id           integer NOT NULL,
    unit_cost            numeric(10,2) NOT NULL,
    lead_time_days       integer,
    PRIMARY KEY (supplier_product_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers (supplier_id),
    FOREIGN KEY (product_id) REFERENCES products (product_id),
    CHECK (unit_cost >= 0),
    CHECK (lead_time_days >= 0)
);

CREATE TABLE purchase_orders (
    order_id                integer,
    store_id                integer NOT NULL,
    supplier_id             integer NOT NULL,
    order_date              date NOT NULL,
    expected_delivery_date  date NOT NULL,
    order_status            varchar(30) NOT NULL,
    PRIMARY KEY (order_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    FOREIGN KEY (supplier_id) REFERENCES suppliers (supplier_id),
    CHECK (expected_delivery_date >= order_date),
    CHECK (order_status IN ('pending', 'submitted', 'partially_received',
                            'received', 'cancelled'))
);

CREATE TABLE purchase_order_items (
    order_item_id     integer,
    order_id          integer NOT NULL,
    product_id        integer NOT NULL,
    quantity_ordered  numeric(12,3) NOT NULL,
    unit_cost         numeric(10,2) NOT NULL,
    PRIMARY KEY (order_item_id),
    FOREIGN KEY (order_id) REFERENCES purchase_orders (order_id),
    FOREIGN KEY (product_id) REFERENCES products (product_id),
    CHECK (quantity_ordered > 0),
    CHECK (unit_cost >= 0)
);

-- a received delivery must have an actual delivery date
CREATE TABLE deliveries (
    delivery_id             integer,
    order_id                integer NOT NULL,
    expected_delivery_date  date NOT NULL,
    actual_delivery_date    date,
    delivery_status         varchar(30) NOT NULL,
    PRIMARY KEY (delivery_id),
    FOREIGN KEY (order_id) REFERENCES purchase_orders (order_id),
    CHECK (delivery_status IN ('scheduled', 'in_transit', 'received',
                               'rejected', 'cancelled')),
    CHECK (delivery_status <> 'received' OR actual_delivery_date IS NOT NULL)
);

CREATE TABLE delivery_items (
    delivery_item_id   integer,
    delivery_id        integer NOT NULL,
    order_item_id      integer NOT NULL,
    quantity_received  numeric(12,3) NOT NULL,
    PRIMARY KEY (delivery_item_id),
    FOREIGN KEY (delivery_id) REFERENCES deliveries (delivery_id),
    FOREIGN KEY (order_item_id) REFERENCES purchase_order_items (order_item_id),
    CHECK (quantity_received > 0)
);

-- Sales and Financial Management

CREATE TABLE sales (
    sale_id         integer,
    store_id        integer NOT NULL,
    employee_id     integer NOT NULL,
    sale_date       timestamp NOT NULL,
    payment_method  varchar(30) NOT NULL,
    PRIMARY KEY (sale_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    FOREIGN KEY (employee_id) REFERENCES employees (employee_id),
    CHECK (payment_method IN ('cash', 'credit_card', 'debit_card', 'gift_card'))
);

CREATE TABLE sale_items (
    sale_item_id     integer,
    sale_id          integer NOT NULL,
    product_id       integer NOT NULL,
    quantity         numeric(12,3) NOT NULL,
    unit_price       numeric(10,2) NOT NULL,
    unit_cost        numeric(10,2) NOT NULL,
    discount_amount  numeric(12,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (sale_item_id),
    FOREIGN KEY (sale_id) REFERENCES sales (sale_id),
    FOREIGN KEY (product_id) REFERENCES products (product_id),
    CHECK (quantity > 0),
    CHECK (unit_price >= 0),
    CHECK (unit_cost >= 0),
    CHECK (discount_amount >= 0 AND discount_amount <= quantity * unit_price)
);

CREATE TABLE operating_expenses (
    expense_id        integer,
    store_id          integer NOT NULL,
    expense_category  varchar(50) NOT NULL,
    expense_date      date NOT NULL,
    amount            numeric(12,2) NOT NULL,
    description       text,
    PRIMARY KEY (expense_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    CHECK (amount > 0),
    CHECK (expense_category IN ('rent', 'utilities', 'payroll', 'maintenance',
                                'marketing', 'insurance', 'other'))
);

