import csv, io, getpass
from pathlib import Path
import psycopg2
from psycopg2 import sql

TABLES = '''stores product_categories suppliers employees products store_locations employee_shifts supplier_products inventory product_placements purchase_orders purchase_order_items deliveries delivery_items sales sale_items operating_expenses inventory_movements'''.split()
root = Path.cwd()
files = {}
for t in TABLES:
    matches = [p / (t + '.csv') for p in (root/'abc_foodmart_output', root/'ABC_Foodmart_12_Synthetic_Tables') if (p/(t+'.csv')).is_file()]
    if len(matches) != 1:
        raise SystemExit(f'Expected one CSV for {t}; found {matches}')
    files[t] = matches[0]
conn = psycopg2.connect(host='localhost', port=5433, dbname='abc_foodmart_checkpoint4', user='postgres', password=getpass.getpass('PostgreSQL password: '))
try:
    with conn:
        with conn.cursor() as cur:
            cur.execute('SET LOCAL search_path TO abc_foodmart, public')
            for t in TABLES:
                cur.execute(sql.SQL('LOCK TABLE {} IN ACCESS EXCLUSIVE MODE').format(sql.Identifier(t)))
                cur.execute(sql.SQL('SELECT count(*) FROM {}').format(sql.Identifier(t)))
                if cur.fetchone()[0]: raise ValueError(f'{t} is not empty. Stopping to avoid duplicates.')
            for t in TABLES:
                cur.execute(sql.SQL('ALTER TABLE {} DISABLE TRIGGER USER').format(sql.Identifier(t)))
            for t in TABLES:
                with files[t].open(encoding='utf-8-sig', newline='') as f:
                    reader = csv.reader(f); columns = next(reader)
                    buf = io.StringIO(); writer = csv.writer(buf, lineterminator='\n')
                    count = 0
                    for row in reader:
                        if t == 'inventory_movements' and row[columns.index('movement_type')] == 'delivery': row[columns.index('movement_type')] = 'replenishment'
                        writer.writerow(row); count += 1
                    buf.seek(0)
                    cur.copy_expert(sql.SQL('COPY {} ({}) FROM STDIN WITH (FORMAT CSV)').format(sql.Identifier(t), sql.SQL(',').join(map(sql.Identifier, columns))).as_string(cur), buf)
                    cur.execute(sql.SQL('SELECT count(*) FROM {}').format(sql.Identifier(t)))
                    if cur.fetchone()[0] != count: raise ValueError(f'Count mismatch: {t}')
                    cur.execute('SELECT pg_get_serial_sequence(%s,%s)', ('abc_foodmart.'+t,columns[0])); seq=cur.fetchone()[0]
                    if seq:
                        cur.execute(sql.SQL('SELECT max({}) FROM {}').format(sql.Identifier(columns[0]),sql.Identifier(t))); maximum=cur.fetchone()[0]
                        if maximum is not None: cur.execute('SELECT setval(%s,%s,true)',(seq,maximum))
                    print(f'{t}: {count:,} rows loaded', flush=True)
            checks = {
                'inventory reconciliation': '''SELECT count(*) FROM inventory i LEFT JOIN (SELECT inventory_id,sum(quantity_change) balance FROM inventory_movements GROUP BY inventory_id) m USING(inventory_id) WHERE i.quantity_on_hand <> coalesce(m.balance,0)''',
                'movement signs': "SELECT count(*) FROM inventory_movements WHERE (movement_type IN ('opening','replenishment','transfer_in') AND quantity_change <= 0) OR (movement_type IN ('sale','transfer_out','spoilage') AND quantity_change >= 0)",
                'placement store mismatch': 'SELECT count(*) FROM product_placements p JOIN inventory i USING(inventory_id) JOIN store_locations l USING(location_id) WHERE i.store_id <> l.store_id',
                'supplier product mismatch': 'SELECT count(*) FROM purchase_order_items p JOIN purchase_orders o USING(order_id) WHERE NOT EXISTS (SELECT 1 FROM supplier_products s WHERE s.supplier_id=o.supplier_id AND s.product_id=p.product_id)',
                'delivery order mismatch': 'SELECT count(*) FROM delivery_items di JOIN deliveries d USING(delivery_id) JOIN purchase_order_items p USING(order_item_id) WHERE d.order_id <> p.order_id',
                'excess delivery quantity': "SELECT count(*) FROM (SELECT p.order_item_id FROM purchase_order_items p JOIN delivery_items di USING(order_item_id) JOIN deliveries d USING(delivery_id) WHERE d.delivery_status NOT IN ('cancelled','rejected') GROUP BY p.order_item_id,p.quantity_ordered HAVING sum(di.quantity_received)>p.quantity_ordered) q",
                'received deliveries without items': "SELECT count(*) FROM deliveries d WHERE delivery_status='received' AND NOT EXISTS (SELECT 1 FROM delivery_items di WHERE di.delivery_id=d.delivery_id)",
                'sales without inventory': 'SELECT count(*) FROM sale_items si JOIN sales s USING(sale_id) WHERE NOT EXISTS (SELECT 1 FROM inventory i WHERE i.store_id=s.store_id AND i.product_id=si.product_id)',
            }
            for name, query in checks.items():
                cur.execute(query); bad=cur.fetchone()[0]; print(f'{name}: {bad} exceptions',flush=True)
                if bad: raise ValueError(f'{name}: {bad} exceptions; import rolled back')
            for t in TABLES:
                cur.execute(sql.SQL('ALTER TABLE {} ENABLE TRIGGER USER').format(sql.Identifier(t)))
    print('SUCCESS: all tables committed; user triggers enabled.')
except Exception as e:
    print(f'IMPORT FAILED: {e}')
    print('Table data and trigger changes rolled back; sequence counters may have advanced.')
    raise SystemExit(1)
finally:
    conn.close()
