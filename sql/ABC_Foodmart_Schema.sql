-- ABC Foodmart Database Schema
-- Angela Yu, Lillian Ho, Sarvenaz Chafik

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
    employment_status  varchar(20) NOT NULL,
    PRIMARY KEY (employee_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    CHECK (employment_status IN ('active', 'on_leave', 'terminated'))
);

-- the pay rate is stored per shift, as overtime and holiday shifts tend to pay more
CREATE TABLE employee_shifts (
    shift_id      integer,
    employee_id   integer NOT NULL,
    store_id      integer NOT NULL,
    shift_start   timestamp NOT NULL,
    shift_end     timestamp NOT NULL,
    shift_type    varchar(20) NOT NULL,
    hourly_rate   numeric(10,2) NOT NULL,
    shift_status  varchar(20) NOT NULL,
    PRIMARY KEY (shift_id),
    FOREIGN KEY (employee_id) REFERENCES employees (employee_id),
    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    CHECK (shift_end > shift_start),
    CHECK (shift_type IN ('regular', 'overtime', 'holiday')),
    CHECK (hourly_rate >= 0),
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
    movement_id      serial,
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

-- each order line appears at most once per delivery
CREATE TABLE delivery_items (
    delivery_id        integer NOT NULL,
    order_item_id      integer NOT NULL,
    quantity_received  numeric(12,3) NOT NULL,
    PRIMARY KEY (delivery_id, order_item_id),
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

-- Triggers

-- 1. A product placement and its shelf location must belong to the same store

CREATE OR REPLACE FUNCTION validate_product_placement()
        RETURNS trigger AS
        $body$
                DECLARE inventory_store integer;
                DECLARE location_store integer;
                BEGIN
                        SELECT store_id INTO inventory_store
                        FROM inventory
                        WHERE inventory_id = NEW.inventory_id;

                        SELECT store_id INTO location_store
                        FROM store_locations
                        WHERE location_id = NEW.location_id;

                        IF inventory_store <> location_store
                        THEN
                        RAISE EXCEPTION 'Inventory and shelf location must belong to the same store.';
                        END IF;
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER validate_product_placement
BEFORE INSERT OR UPDATE ON product_placements
FOR EACH ROW EXECUTE PROCEDURE validate_product_placement();

-- 2. a purchase order item must be sold by the order's supplier

CREATE OR REPLACE FUNCTION validate_supplier_product()
        RETURNS trigger AS
        $body$
                DECLARE order_supplier integer;
                BEGIN
                        SELECT supplier_id INTO order_supplier
                        FROM purchase_orders
                        WHERE order_id = NEW.order_id;

                        IF NOT EXISTS (SELECT *
                                       FROM supplier_products
                                       WHERE supplier_id = order_supplier
                                       AND product_id = NEW.product_id)
                        THEN
                        RAISE EXCEPTION 'This supplier does not sell this product.';
                        END IF;
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER validate_supplier_product
BEFORE INSERT OR UPDATE ON purchase_order_items
FOR EACH ROW EXECUTE PROCEDURE validate_supplier_product();

-- 3. A delivery item must match its order, the delivery must not be
--    received yet, and the total received cannot exceed the amount ordered

CREATE OR REPLACE FUNCTION validate_delivery_item()
        RETURNS trigger AS
        $body$
                DECLARE delivery_order integer;
                DECLARE item_order integer;
                DECLARE delivery_state varchar(30);
                DECLARE ordered numeric(12,3);
                DECLARE already_received numeric(12,3);
                BEGIN
                        SELECT order_id, delivery_status INTO delivery_order, delivery_state
                        FROM deliveries
                        WHERE delivery_id = NEW.delivery_id;

                        SELECT order_id, quantity_ordered INTO item_order, ordered
                        FROM purchase_order_items
                        WHERE order_item_id = NEW.order_item_id;

                        SELECT COALESCE(SUM(quantity_received), 0) INTO already_received
                        FROM delivery_items
                        WHERE order_item_id = NEW.order_item_id;

                        IF delivery_order <> item_order
                        THEN
                        RAISE EXCEPTION 'Delivery item must belong to the same order as the delivery.';
                        END IF;

                        IF delivery_state = 'received'
                        THEN
                        RAISE EXCEPTION 'Items cannot be added to a received delivery.';
                        END IF;

                        IF already_received + NEW.quantity_received > ordered
                        THEN
                        RAISE EXCEPTION 'Total received cannot exceed the quantity ordered.';
                        END IF;
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER validate_delivery_item
BEFORE INSERT ON delivery_items
FOR EACH ROW EXECUTE PROCEDURE validate_delivery_item();

-- 4. updates the store's stock count every time a movement is added
--    (stock can't go below zero because of the CHECK on quantity_on_hand)

CREATE OR REPLACE FUNCTION update_inventory_balance()
        RETURNS trigger AS
        $body$
                BEGIN
                        IF NEW.movement_type IN ('opening', 'replenishment', 'transfer_in')
                           AND NEW.quantity_change < 0
                        THEN
                        RAISE EXCEPTION 'Stock additions must be positive.';
                        END IF;

                        IF NEW.movement_type IN ('sale', 'transfer_out', 'spoilage')
                           AND NEW.quantity_change > 0
                        THEN
                        RAISE EXCEPTION 'Stock reductions must be negative.';
                        END IF;

                        UPDATE inventory
                        SET quantity_on_hand = quantity_on_hand + NEW.quantity_change,
                            last_updated = CURRENT_TIMESTAMP
                        WHERE inventory_id = NEW.inventory_id;
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER update_inventory_balance
AFTER INSERT ON inventory_movements
FOR EACH ROW EXECUTE PROCEDURE update_inventory_balance();

-- 5. a sale lowers the store's inventory for that product

CREATE OR REPLACE FUNCTION deduct_sales_inventory()
        RETURNS trigger AS
        $body$
                DECLARE sale_store integer;
                DECLARE sale_time timestamp;
                DECLARE stock_record integer;
                BEGIN
                        SELECT store_id, sale_date INTO sale_store, sale_time
                        FROM sales
                        WHERE sale_id = NEW.sale_id;

                        SELECT inventory_id INTO stock_record
                        FROM inventory
                        WHERE store_id = sale_store
                        AND product_id = NEW.product_id;

                        IF stock_record IS NULL
                        THEN
                        RAISE EXCEPTION 'This product is not stocked at this store.';
                        END IF;

                        INSERT INTO inventory_movements
                               (inventory_id, movement_type, quantity_change, movement_date, notes)
                        VALUES (stock_record, 'sale', -NEW.quantity, sale_time,
                                'Sale item ID: ' || NEW.sale_item_id);
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER deduct_sales_inventory
AFTER INSERT ON sale_items
FOR EACH ROW EXECUTE PROCEDURE deduct_sales_inventory();

-- 6. when a delivery is marked received, its items are added to the store's inventory

CREATE OR REPLACE FUNCTION replenish_delivery_inventory()
        RETURNS trigger AS
        $body$
                BEGIN
                        IF NEW.delivery_status = 'received' AND OLD.delivery_status <> 'received'
                        THEN
                                IF NOT EXISTS (SELECT *
                                               FROM delivery_items
                                               WHERE delivery_id = NEW.delivery_id)
                                THEN
                                RAISE EXCEPTION 'A delivery must have items before it is received.';
                                END IF;

                                INSERT INTO inventory_movements
                                       (inventory_id, movement_type, quantity_change, movement_date, notes)
                                SELECT i.inventory_id,
                                       'replenishment',
                                       di.quantity_received,
                                       NEW.actual_delivery_date,
                                       'Delivery ID: ' || NEW.delivery_id
                                FROM delivery_items di
                                JOIN purchase_order_items poi ON di.order_item_id = poi.order_item_id
                                JOIN purchase_orders po ON poi.order_id = po.order_id
                                JOIN inventory i ON i.store_id = po.store_id AND i.product_id = poi.product_id
                                WHERE di.delivery_id = NEW.delivery_id;
                        END IF;
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER replenish_delivery_inventory
AFTER UPDATE OF delivery_status ON deliveries
FOR EACH ROW EXECUTE PROCEDURE replenish_delivery_inventory();

-- 7. A new delivery can't start as received, so its items are listed before the stock is added

CREATE OR REPLACE FUNCTION check_new_delivery()
        RETURNS trigger AS
        $body$
                BEGIN
                        IF NEW.delivery_status = 'received'
                        THEN
                        RAISE EXCEPTION 'Add the delivery items before marking a delivery received.';
                        END IF;
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER check_new_delivery
BEFORE INSERT ON deliveries
FOR EACH ROW EXECUTE PROCEDURE check_new_delivery();

-- 8. A received delivery cannot be changed

CREATE OR REPLACE FUNCTION protect_received_delivery()
        RETURNS trigger AS
        $body$
                BEGIN
                        IF OLD.delivery_status = 'received'
                        THEN
                        RAISE EXCEPTION 'Received deliveries cannot be changed.';
                        END IF;
                        RETURN NEW;
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER protect_received_delivery
BEFORE UPDATE ON deliveries
FOR EACH ROW EXECUTE PROCEDURE protect_received_delivery();

-- 9. Recorded sale items, movements and delivery items cannot be changed or deleted

CREATE OR REPLACE FUNCTION protect_posted_records()
        RETURNS trigger AS
        $body$
                BEGIN
                        RAISE EXCEPTION 'Recorded entries cannot be changed or deleted.';
                END;
        $body$
LANGUAGE plpgsql;

CREATE TRIGGER protect_sale_items
BEFORE UPDATE OR DELETE ON sale_items
FOR EACH ROW EXECUTE PROCEDURE protect_posted_records();

CREATE TRIGGER protect_inventory_movements
BEFORE UPDATE OR DELETE ON inventory_movements
FOR EACH ROW EXECUTE PROCEDURE protect_posted_records();

CREATE TRIGGER protect_delivery_items
BEFORE UPDATE OR DELETE ON delivery_items
FOR EACH ROW EXECUTE PROCEDURE protect_posted_records();
