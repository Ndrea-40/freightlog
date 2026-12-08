from psycopg.rows import dict_row

from db import get_connection


# dictionary used for storing sorting options
SORT_OPTIONS = {
    "name": "COALESCE(party.company_name, party.last_name), party.first_name",
    "newest": "party.created_at DESC",
    "oldest": "party.created_at ASC",
}


def get_party_by_id(party_id):
    """Get party by id. Used by update_party()"""
    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute(
            "SELECT * FROM party WHERE party_id = %s",
            (party_id,),
        )
        return cur.fetchone()


def get_parties(name=None, tax_id=None, status="all", sort="newest"):
    """Return the parties, filtered and sorted by the given parameters."""

    conditions = []
    params = []

    if name:
        conditions.append(
            """(
                party.company_name ILIKE %s
                OR party.first_name ILIKE %s
                OR party.last_name ILIKE %s
                OR (party.first_name || ' ' || party.last_name) ILIKE %s
                OR (party.last_name || ' ' || party.first_name) ILIKE %s
            )"""
        )
        params.append(f"%{name}%")
        params.append(f"%{name}%")
        params.append(f"%{name}%")
        params.append(f"%{name}%")
        params.append(f"%{name}%")
    if tax_id:
        conditions.append(
            "(party.tax_identifier ILIKE %s OR party.vat_number ILIKE %s)"
        )
        params.append(f"{tax_id}%")
        params.append(f"{tax_id}%")
    if status == "active":
        conditions.append("party.is_active")
    elif status == "inactive":
        conditions.append("NOT party.is_active")

    if sort in SORT_OPTIONS:
        order_by = SORT_OPTIONS[sort]
    else:
        order_by = SORT_OPTIONS["newest"]

    where = ""
    if conditions:
        where = "WHERE " + " AND ".join(conditions)

    query = f"""
        SELECT 
            party.party_id,
            party.company_name,
            party.first_name,
            party.last_name,
            party.vat_number,
            party.tax_identifier,
            party.phone,
            party.email,
            party.is_active,
            party.created_at
        FROM party
        {where}
        ORDER BY {order_by}
        """

    with get_connection() as conn, conn.cursor(row_factory=dict_row) as cur:
        cur.execute(query, params)
        return cur.fetchall()


def create_party(
    company_name,
    first_name,
    last_name,
    vat_number,
    tax_identifier,
    phone,
    email,
):
    """Add a new party"""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            """INSERT INTO party 
            (company_name, first_name, last_name, vat_number, tax_identifier, phone, email)
            VALUES (%s, %s, %s, %s, %s, %s, %s)""",
            (
                company_name,
                first_name,
                last_name,
                vat_number,
                tax_identifier,
                phone,
                email,
            ),
        )


def update_party(
    company_name,
    first_name,
    last_name,
    vat_number,
    tax_identifier,
    phone,
    email,
    party_id,
):
    """Modify an existing party"""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            """UPDATE party
            SET company_name = %s, first_name = %s, last_name = %s,
            vat_number = %s, tax_identifier = %s, phone = %s,
            email = %s
            WHERE party_id = %s""",
            (
                company_name,
                first_name,
                last_name,
                vat_number,
                tax_identifier,
                phone,
                email,
                party_id,
            ),
        )


def deactivate_party(party_id):
    """Mark a party as inactive: it stays in the database and in the list."""
    with get_connection() as conn, conn.cursor() as cur:
        cur.execute(
            "UPDATE party SET is_active = false WHERE party_id = %s",
            (party_id,),
        )
