from psycopg.rows import dict_row

from db import get_connection


# dictionary used for storing sorting options
SORT_OPTIONS = {
    "name": "warehouse.name, warehouse.city",
    "city": "warehouse.city, warehouse.name",
    "newest": "warehouse.created_at DESC",
    "oldest": "warehouse.created_at ASC",
}


def get_warehouse_by_id(warehouse_id):
    """Return one warehouse, or None if the id doesn't exist."""
    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute(
            "SELECT * FROM warehouse WHERE warehouse_id = %s",
            (warehouse_id,),
        )
        return cur.fetchone()


def get_warehouses(
    name=None,
    city=None,
    status="all",
    sort="name",
):
    """Return the warehouses, filtered and sorted by the given parameters."""

    conditions = []
    params = []

    if name:
        conditions.append("warehouse.name ILIKE %s")
        params.append(f"%{name}%")
    if city:
        conditions.append("warehouse.city ILIKE %s")
        params.append(f"%{city}%")
    if status == "active":
        conditions.append("warehouse.is_active")
    elif status == "inactive":
        conditions.append("NOT warehouse.is_active")

    if sort in SORT_OPTIONS:
        order_by = SORT_OPTIONS[sort]
    else:
        order_by = SORT_OPTIONS["name"]

    where = ""
    if conditions:
        where = "WHERE " + " AND ".join(conditions)

    query = f"""
        SELECT
            warehouse.warehouse_id,
            warehouse.name,
            warehouse.street,
            warehouse.postal_code,
            warehouse.city,
            warehouse.province,
            warehouse.country_code,
            warehouse.is_active,
            warehouse.created_at
        FROM warehouse
        {where}
        ORDER BY {order_by}
        """

    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute(query, params)
        return cur.fetchall()


def create_warehouse(name, street, postal_code, city, province, country_code):
    """Add a new warehouse"""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            """INSERT INTO warehouse
            (name, street, postal_code, city, province, country_code)
            VALUES (%s, %s, %s, %s, %s, %s)""",
            (name, street, postal_code, city, province, country_code),
        )


def update_warehouse(
    name, street, postal_code, city, province, country_code, warehouse_id
):
    """Modify an existing warehouse"""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            """UPDATE warehouse
            SET name = %s, street = %s, postal_code = %s, city = %s,
                province = %s, country_code = %s
            WHERE warehouse_id = %s""",
            (name, street, postal_code, city, province, country_code, warehouse_id),
        )


def deactivate_warehouse(warehouse_id):
    """Mark a warehouse as inactive: it stays in the database and in the list."""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            "UPDATE warehouse SET is_active = false WHERE warehouse_id = %s",
            (warehouse_id,),
        )
