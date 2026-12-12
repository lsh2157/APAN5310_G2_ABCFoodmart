
BEGIN;
SET search_path TO public;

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

    FOREIGN KEY (store_id) REFERENCES stores (store_id),
    CONSTRAINT uq_store_locations_store_aisle_shelf UNIQUE (store_id, aisle_number, shelf_number)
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

    CHECK (reorder_level >= 0),
    CONSTRAINT uq_inventory_store_product UNIQUE (store_id, product_id)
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

    CHECK (lead_time_days >= 0),
    CONSTRAINT uq_supplier_products_supplier_product UNIQUE (supplier_id, product_id)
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

    CHECK (quantity_received > 0),
    CONSTRAINT uq_delivery_items_delivery_order_item UNIQUE (delivery_id, order_item_id)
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


----- Integrity and constraints

-- Product placement validation

CREATE OR REPLACE FUNCTION validate_product_placement()

RETURNS TRIGGER AS $$

DECLARE

    inventory_store_id INTEGER;

    location_store_id INTEGER;

BEGIN

    SELECT store_id

    INTO inventory_store_id

    FROM inventory

    WHERE inventory_id = NEW.inventory_id;

    SELECT store_id

    INTO location_store_id

    FROM store_locations

    WHERE location_id = NEW.location_id;

    IF inventory_store_id IS DISTINCT FROM location_store_id THEN

        RAISE EXCEPTION

            'Inventory and shelf location must belong to the same store.';

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_product_placement

BEFORE INSERT OR UPDATE

ON product_placements

FOR EACH ROW

EXECUTE FUNCTION validate_product_placement();

-- Supplier product validation

CREATE OR REPLACE FUNCTION validate_supplier_product()

RETURNS TRIGGER AS $$

DECLARE

    po_supplier_id INTEGER;

BEGIN

    SELECT supplier_id

    INTO po_supplier_id

    FROM purchase_orders

    WHERE order_id = NEW.order_id;

    IF NOT EXISTS (

        SELECT 1

        FROM supplier_products

        WHERE supplier_id = po_supplier_id

        AND product_id = NEW.product_id

    ) THEN

        RAISE EXCEPTION

            'The selected supplier does not supply this product.';

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_supplier_product

BEFORE INSERT OR UPDATE

ON purchase_order_items

FOR EACH ROW

EXECUTE FUNCTION validate_supplier_product();

-- Delivery order validation

CREATE OR REPLACE FUNCTION validate_delivery_order()

RETURNS TRIGGER AS $$

DECLARE

    delivery_order_id INTEGER;

    item_order_id INTEGER;

BEGIN

    SELECT order_id

    INTO delivery_order_id

    FROM deliveries

    WHERE delivery_id = NEW.delivery_id;

    SELECT order_id

    INTO item_order_id

    FROM purchase_order_items

    WHERE order_item_id = NEW.order_item_id;

    IF delivery_order_id IS DISTINCT FROM item_order_id THEN

        RAISE EXCEPTION

            'Delivery item must belong to the same purchase order as the delivery.';

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_delivery_order

BEFORE INSERT OR UPDATE

ON delivery_items

FOR EACH ROW

EXECUTE FUNCTION validate_delivery_order();

-- Delivery quantity validation

CREATE OR REPLACE FUNCTION validate_delivery_quantity()

RETURNS TRIGGER AS $$

DECLARE

    ordered_qty NUMERIC(12,3);

    received_qty NUMERIC;

BEGIN

    SELECT quantity_ordered

    INTO ordered_qty

    FROM purchase_order_items

    WHERE order_item_id = NEW.order_item_id

    FOR UPDATE;

    SELECT COALESCE(SUM(quantity_received), 0)

    INTO received_qty

    FROM delivery_items

    WHERE order_item_id = NEW.order_item_id

    AND delivery_item_id IS DISTINCT FROM NEW.delivery_item_id;

    IF received_qty + NEW.quantity_received > ordered_qty THEN

        RAISE EXCEPTION

            'Total received quantity cannot exceed the ordered quantity.';

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_delivery_quantity

BEFORE INSERT OR UPDATE

ON delivery_items

FOR EACH ROW

EXECUTE FUNCTION validate_delivery_quantity();

-- Inventory movement and stock balance update

CREATE OR REPLACE FUNCTION update_inventory_balance()

RETURNS TRIGGER AS $$

BEGIN

    IF NEW.movement_type IN (

        'opening', 'replenishment', 'transfer_in'

    ) AND NEW.quantity_change <= 0 THEN

        RAISE EXCEPTION

            'Stock additions must have a positive quantity.';

    END IF;

    IF NEW.movement_type IN (

        'sale', 'transfer_out', 'spoilage'

    ) AND NEW.quantity_change >= 0 THEN

        RAISE EXCEPTION

            'Stock reductions must have a negative quantity.';

    END IF;

    UPDATE inventory

    SET quantity_on_hand = quantity_on_hand + NEW.quantity_change,

        last_updated = CURRENT_TIMESTAMP

    WHERE inventory_id = NEW.inventory_id

    AND quantity_on_hand + NEW.quantity_change >= 0;

    IF NOT FOUND THEN

        RAISE EXCEPTION

            'Invalid inventory record or insufficient stock.';

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_update_inventory_balance

AFTER INSERT

ON inventory_movements

FOR EACH ROW

EXECUTE FUNCTION update_inventory_balance();

-- Automatic sales inventory deduction

CREATE OR REPLACE FUNCTION deduct_sales_inventory()

RETURNS TRIGGER AS $$

DECLARE

    sales_store_id INTEGER;

    target_inventory_id INTEGER;

    transaction_date TIMESTAMP;

BEGIN

    SELECT store_id, sale_date

    INTO sales_store_id, transaction_date

    FROM sales

    WHERE sale_id = NEW.sale_id;

    SELECT inventory_id

    INTO target_inventory_id

    FROM inventory

    WHERE store_id = sales_store_id

    AND product_id = NEW.product_id;

    IF target_inventory_id IS NULL THEN

        RAISE EXCEPTION

            'Product inventory does not exist at this store.';

    END IF;

    INSERT INTO inventory_movements (

        inventory_id,

        movement_type,

        quantity_change,

        movement_date,

        notes

    )

    VALUES (

        target_inventory_id,

        'sale',

        -NEW.quantity,

        transaction_date,

        'Sale item ID: ' || NEW.sale_item_id

    );

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_deduct_sales_inventory

AFTER INSERT

ON sale_items

FOR EACH ROW

EXECUTE FUNCTION deduct_sales_inventory();

-- Automatic delivery inventory replenishment

CREATE OR REPLACE FUNCTION replenish_delivery_inventory()

RETURNS TRIGGER AS $$

DECLARE

    delivery_store_id INTEGER;

    target_inventory_id INTEGER;

    item RECORD;

BEGIN

    IF NEW.delivery_status = 'received'

    AND OLD.delivery_status IS DISTINCT FROM 'received' THEN

        SELECT store_id

        INTO delivery_store_id

        FROM purchase_orders

        WHERE order_id = NEW.order_id;

        IF NOT EXISTS (

            SELECT 1

            FROM delivery_items

            WHERE delivery_id = NEW.delivery_id

        ) THEN

            RAISE EXCEPTION

                'A delivery must contain items before being received.';

        END IF;

        FOR item IN

            SELECT di.quantity_received, poi.product_id

            FROM delivery_items di

            JOIN purchase_order_items poi

                ON di.order_item_id = poi.order_item_id

            WHERE di.delivery_id = NEW.delivery_id

        LOOP

            SELECT inventory_id

            INTO target_inventory_id

            FROM inventory

            WHERE store_id = delivery_store_id

            AND product_id = item.product_id;

            IF target_inventory_id IS NULL THEN

                RAISE EXCEPTION

                    'Product inventory does not exist at the receiving store.';

            END IF;

            INSERT INTO inventory_movements (

                inventory_id,

                movement_type,

                quantity_change,

                movement_date,

                notes

            )

            VALUES (

                target_inventory_id,

                'replenishment',

                item.quantity_received,

                NEW.actual_delivery_date,

                'Delivery ID: ' || NEW.delivery_id

            );

        END LOOP;

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_replenish_delivery_inventory

AFTER UPDATE OF delivery_status

ON deliveries

FOR EACH ROW

EXECUTE FUNCTION replenish_delivery_inventory();

-- Protect posted inventory and sales records

CREATE OR REPLACE FUNCTION protect_posted_records()

RETURNS TRIGGER AS $$

BEGIN

    RAISE EXCEPTION

        'Posted records cannot be updated or deleted.';

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_protect_inventory_movements

BEFORE UPDATE OR DELETE

ON inventory_movements

FOR EACH ROW

EXECUTE FUNCTION protect_posted_records();

CREATE TRIGGER trg_protect_sale_items

BEFORE UPDATE OR DELETE

ON sale_items

FOR EACH ROW

EXECUTE FUNCTION protect_posted_records();

-- Protect received deliveries

CREATE OR REPLACE FUNCTION protect_received_delivery()

RETURNS TRIGGER AS $$

BEGIN

    IF TG_OP = 'INSERT' THEN

        IF NEW.delivery_status = 'received' THEN

            RAISE EXCEPTION

                'Create the delivery and its items before marking it received.';

        END IF;

        RETURN NEW;

    END IF;

    IF OLD.delivery_status = 'received' THEN

        RAISE EXCEPTION

            'Received deliveries cannot be updated or deleted.';

    END IF;

    IF TG_OP = 'DELETE' THEN

        RETURN OLD;

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_protect_received_delivery

BEFORE INSERT OR UPDATE OR DELETE

ON deliveries

FOR EACH ROW

EXECUTE FUNCTION protect_received_delivery();

-- Protect received delivery items

CREATE OR REPLACE FUNCTION protect_received_delivery_items()

RETURNS TRIGGER AS $$

DECLARE

    current_status VARCHAR(30);

BEGIN

    IF TG_OP IN ('UPDATE', 'DELETE') THEN

        SELECT delivery_status

        INTO current_status

        FROM deliveries

        WHERE delivery_id = OLD.delivery_id

        FOR UPDATE;

        IF current_status = 'received' THEN

            RAISE EXCEPTION

                'Items in a received delivery cannot be modified.';

        END IF;

    END IF;

    IF TG_OP IN ('INSERT', 'UPDATE') THEN

        SELECT delivery_status

        INTO current_status

        FROM deliveries

        WHERE delivery_id = NEW.delivery_id

        FOR UPDATE;

        IF current_status = 'received' THEN

            RAISE EXCEPTION

                'Items cannot be added to a received delivery.';

        END IF;

    END IF;

    IF TG_OP = 'DELETE' THEN

        RETURN OLD;

    END IF;

    RETURN NEW;

END;

$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_protect_received_delivery_items

BEFORE INSERT OR UPDATE OR DELETE

ON delivery_items

FOR EACH ROW

EXECUTE FUNCTION protect_received_delivery_items();


----- Supporting indexes

CREATE INDEX idx_employees_store_id
    ON employees (store_id);
CREATE INDEX idx_employee_shifts_store_start
    ON employee_shifts (store_id, shift_start);
CREATE INDEX idx_employee_shifts_employee_start
    ON employee_shifts (employee_id, shift_start);
CREATE INDEX idx_products_category_id
    ON products (category_id);
CREATE INDEX idx_inventory_product_id
    ON inventory (product_id);
CREATE INDEX idx_product_placements_location_id
    ON product_placements (location_id);
CREATE INDEX idx_inventory_movements_inventory_date
    ON inventory_movements (inventory_id, movement_date);
CREATE INDEX idx_supplier_products_product_id
    ON supplier_products (product_id);
CREATE INDEX idx_purchase_orders_store_date
    ON purchase_orders (store_id, order_date);
CREATE INDEX idx_purchase_orders_supplier_id
    ON purchase_orders (supplier_id);
CREATE INDEX idx_purchase_order_items_order_id
    ON purchase_order_items (order_id);
CREATE INDEX idx_purchase_order_items_product_id
    ON purchase_order_items (product_id);
CREATE INDEX idx_deliveries_order_id
    ON deliveries (order_id);
CREATE INDEX idx_delivery_items_order_item_id
    ON delivery_items (order_item_id);
CREATE INDEX idx_sales_store_date
    ON sales (store_id, sale_date);
CREATE INDEX idx_sales_employee_id
    ON sales (employee_id);
CREATE INDEX idx_sale_items_sale_id
    ON sale_items (sale_id);
CREATE INDEX idx_sale_items_product_id
    ON sale_items (product_id);
CREATE INDEX idx_operating_expenses_store_date
    ON operating_expenses (store_id, expense_date);


----- Schema check
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

COMMIT;

