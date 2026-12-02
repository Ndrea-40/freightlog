from psycopg.rows import dict_row

from db import get_connection


# dictionary used for storing sorting options
SORT_OPTIONS = {
    "plate": "vehicle.plate_number",
    "type": "vehicle_type.code, vehicle.plate_number",
    "newest": "vehicle.created_at DESC",
    "oldest": "vehicle.created_at ASC",
}


def get_vehicles(search=None, vehicle_type_id=None, status="all", sort="plate"):
    """Return the vehicles, filtered and sorted by the given parameters."""

    conditions = []
    params = []

    if search:
        conditions.append("vehicle.plate_number ILIKE %s")
        params.append(f"%{search}%")
    if vehicle_type_id:
        conditions.append("vehicle.vehicle_type_id = %s")
        params.append(vehicle_type_id)
    if status == "active":
        conditions.append("vehicle.is_active")
    elif status == "inactive":
        conditions.append("NOT vehicle.is_active")

    if sort in SORT_OPTIONS:
        order_by = SORT_OPTIONS[sort]
    else:
        order_by = SORT_OPTIONS["plate"]

    where = ""
    if conditions:
        where = "WHERE " + " AND ".join(conditions)

    query = f"""
        SELECT
            vehicle.vehicle_id,
            vehicle.plate_number,
            vehicle_type.code AS type_code,
            vehicle.is_active,
            vehicle.created_at
        FROM vehicle
        JOIN vehicle_type ON vehicle.vehicle_type_id = vehicle_type.vehicle_type_id
        {where}
        ORDER BY {order_by}
        """

    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute(query, params)
        return cur.fetchall()
