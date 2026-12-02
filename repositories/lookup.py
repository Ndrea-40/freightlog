from psycopg.rows import dict_row

from db import get_connection


def get_vehicle_types():
    """Return all vehicle types, for drop-down lists."""
    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute("SELECT * FROM vehicle_type ORDER BY vehicle_type_id")
        return cur.fetchall()
