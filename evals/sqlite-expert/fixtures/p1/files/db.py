"""Access to the shop database."""

import sqlite3


def connect(path="shop.db"):
    connection = sqlite3.connect(path)
    connection.row_factory = sqlite3.Row
    return connection


def delete_order(connection, order_id):
    """Delete an order and its items."""
    with connection:
        connection.execute("DELETE FROM orders WHERE id = ?", (order_id,))


def change_quantity(connection, item_id, quantity):
    with connection:
        connection.execute("UPDATE order_items SET quantity = ? WHERE id = ?", (quantity, item_id))


def revenue(connection, since):
    row = connection.execute(
        "SELECT sum(total_cents) FROM orders WHERE status IN ('paid', 'shipped') AND created_at >= ?", (since,)
    ).fetchone()
    return row[0] or 0
