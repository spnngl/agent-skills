"""Queries on the catalog database."""

import sqlite3

PAGE_SIZE = 500


def connect(path="catalog.db"):
    return sqlite3.connect(path)


def search_products(connection, prefix):
    """Products whose name starts with `prefix`, in any case."""
    return connection.execute(
        "SELECT id, name, price_cents FROM products WHERE name LIKE ? || '%' ORDER BY name, id", (prefix,)
    ).fetchall()


def events_for_sku(connection, sku):
    """Events about one product, oldest first."""
    return connection.execute(
        "SELECT id, created_at, kind FROM events WHERE json_extract(attrs, '$.sku') = ? ORDER BY created_at, id",
        (sku,),
    ).fetchall()


def events_page(connection, page):
    return connection.execute(
        "SELECT id, created_at, kind FROM events ORDER BY created_at DESC, id DESC LIMIT ? OFFSET ?",
        (PAGE_SIZE, page * PAGE_SIZE),
    ).fetchall()


def export_events(connection):
    """Every event, newest first, read one page at a time."""
    page = 0
    while rows := events_page(connection, page):
        yield from rows
        page += 1
