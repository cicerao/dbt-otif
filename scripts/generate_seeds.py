"""Generate the synthetic seed files. Every row is made up and the script is seeded.

The data is a small order to invoice flow for a packaging plant: customers,
products, sales orders with a promised date, production orders, and invoice
lines. It carries the cases that make on time in full hard to define:
partial deliveries, a second invoice that completes an order late, invoices
that were cancelled, over delivery, and orders that are not due yet.
"""
import csv
import random
from datetime import date, timedelta
from pathlib import Path

SEEDS = Path(__file__).resolve().parents[1] / "seeds"
GROUPS = {"Alfa Foods": "south", "Beta Retail": "south", "Gama Export": "southeast", "Delta Agro": "midwest"}
STATES = {"south": ["PR", "SC", "RS"], "southeast": ["SP", "MG"], "midwest": ["MT", "GO"]}
PRODUCTS = {"corrugated box": ["regular slotted", "die cut", "tray"], "corrugated sheet": ["single wall", "double wall"]}


def write(name: str, header: list[str], rows: list[list]) -> None:
    with (SEEDS / f"{name}.csv").open("w", newline="") as f:
        csv.writer(f).writerows([header, *rows])


def main() -> None:
    rng = random.Random(21)
    customers, products = [], []
    for cid in range(1, 41):
        group = rng.choice(list(GROUPS))
        customers.append([cid, f"{group} unit {cid:02d}", group, rng.choice(STATES[GROUPS[group]]), GROUPS[group]])
    pid = 0
    for product, subs in PRODUCTS.items():
        for sub in subs:
            for size in ("small", "medium", "large"):
                pid += 1
                products.append([pid, f"{sub} {size}", product, sub])

    orders, lines, production, invoices = [], [], [], []
    invoice_id = 9000
    for oid in range(1, 1201):
        ordered = date(2026, 4, 1) + timedelta(days=rng.randint(0, 95))
        promised = ordered + timedelta(days=rng.randint(5, 14))
        orders.append([oid, rng.randint(1, 40), ordered.isoformat(), promised.isoformat()])
        for line in range(1, rng.randint(1, 3) + 1):
            qty = rng.choice([500, 1000, 2000, 5000])
            lines.append([oid, line, rng.randint(1, pid), qty])
            # Production usually finishes two days before the promise. Sometimes it slips.
            finished = promised - timedelta(days=2) + timedelta(days=rng.choice([0] * 12 + [1, 3, 3, 6]))
            production.append([f"PO-{oid}-{line}", oid, line, finished.isoformat()])
            if finished > date(2026, 6, 30):
                continue  # not produced yet as of the end of June, so nothing was invoiced
            ship = max(finished, promised - timedelta(days=1)) + timedelta(days=rng.choice([0] * 7 + [1, 2]))
            case = rng.random()
            if case < 0.70:        # one invoice, full quantity
                parts = [(ship, qty)]
            elif case < 0.82:      # two invoices, the second one completes the order later
                first = int(qty * rng.choice([0.4, 0.6]))
                parts = [(ship, first), (ship + timedelta(days=rng.randint(1, 6)), qty - first)]
            elif case < 0.90:      # short delivery that was never completed
                parts = [(ship, int(qty * 0.8))]
            elif case < 0.95:      # over delivery
                parts = [(ship, int(qty * 1.05))]
            else:                  # an invoice was cancelled and issued again later
                invoice_id += 1
                invoices.append([invoice_id, ship.isoformat(), oid, line, qty, "cancelled"])
                parts = [(ship + timedelta(days=rng.randint(1, 4)), qty)]
            for when, amount in parts:
                if when <= date(2026, 6, 30):
                    invoice_id += 1
                    invoices.append([invoice_id, when.isoformat(), oid, line, amount, "authorized"])

    write("raw_customers", ["customer_id", "customer_name", "customer_group", "state", "region"], customers)
    write("raw_products", ["product_id", "product_name", "product_family", "subproduct"], products)
    write("raw_sales_orders", ["order_id", "customer_id", "order_date", "promised_date"], orders)
    write("raw_order_lines", ["order_id", "line_no", "product_id", "quantity_ordered"], lines)
    write("raw_production_orders", ["production_order_id", "order_id", "line_no", "finished_date"], production)
    write("raw_invoice_lines", ["invoice_id", "invoice_date", "order_id", "line_no", "quantity_invoiced", "status"], invoices)
    print(f"{len(orders)} orders, {len(lines)} lines, {len(invoices)} invoice lines")


if __name__ == "__main__":
    main()
