from psycopg.rows import dict_row

from db import get_connection


# dictionary used for storing sorting options
SORT_OPTIONS = {
    "first_name": "driver.first_name, driver.last_name",
    "last_name": "driver.last_name, driver.first_name",
    "newest": "driver.created_at DESC",
    "oldest": "driver.created_at ASC",
}


def get_driver_by_id(driver_id):
    """Return one driver, or None if the id doesn't exist."""
    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute(
            "SELECT * FROM driver WHERE driver_id = %s",
            (driver_id,),
        )
        return cur.fetchone()


def get_drivers(
    first_name=None,
    last_name=None,
    license_number=None,
    status="all",
    sort="last_name",
):
    """Return the drivers, filtered and sorted by the given parameters."""

    conditions = []
    params = []

    if first_name:
        conditions.append("driver.first_name ILIKE %s")
        params.append(f"{first_name}%")
    if last_name:
        conditions.append("driver.last_name ILIKE %s")
        params.append(f"{last_name}%")
    if license_number:
        conditions.append("driver.license_number ILIKE %s")
        params.append(f"{license_number}%")
    if status == "active":
        conditions.append("driver.is_active")
    elif status == "inactive":
        conditions.append("NOT driver.is_active")

    if sort in SORT_OPTIONS:
        order_by = SORT_OPTIONS[sort]
    else:
        order_by = SORT_OPTIONS["last_name"]

    where = ""
    if conditions:
        where = "WHERE " + " AND ".join(conditions)

    query = f"""
        SELECT
            driver.driver_id,
            driver.first_name,
            driver.last_name,
            driver.license_number,
            driver.phone,
            driver.is_active,
            driver.created_at
        FROM driver
        {where}
        ORDER BY {order_by}
        """

    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute(query, params)
        return cur.fetchall()


def create_driver(first_name, last_name, license_number, phone):
    """Add a new driver"""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            "INSERT INTO driver (first_name, last_name, license_number, phone) VALUES (%s, %s, %s, %s)",
            (first_name, last_name, license_number, phone),
        )


def update_driver(first_name, last_name, license_number, phone, driver_id):
    """Modify an existing driver"""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            """UPDATE driver
            SET first_name = %s, last_name = %s, license_number = %s, phone = %s
            WHERE driver_id = %s""",
            (first_name, last_name, license_number, phone, driver_id),
        )


def deactivate_driver(driver_id):
    """Mark a driver as inactive: it stays in the database and in the list."""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            "UPDATE driver SET is_active = false WHERE driver_id = %s",
            (driver_id,),
        )
