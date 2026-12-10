from flask import Flask, abort, redirect, render_template, request, url_for
from psycopg.errors import ForeignKeyViolation, UniqueViolation

from repositories.drivers import (
    create_driver,
    deactivate_driver,
    get_driver_by_id,
    get_drivers,
    update_driver,
)
from repositories.lookup import get_countries, get_vehicle_types
from repositories.parties import (
    create_party,
    deactivate_party,
    get_parties,
    get_party_by_id,
    update_party,
)
from repositories.validation import email_error, license_error, phone_error
from repositories.vehicles import (
    create_vehicle,
    deactivate_vehicle,
    get_vehicle_by_id,
    get_vehicles,
    update_vehicle,
)
from repositories.warehouses import (
    create_warehouse,
    deactivate_warehouse,
    get_warehouse_by_id,
    get_warehouses,
    update_warehouse,
)

app = Flask(__name__)


@app.route("/")
def home_page():
    return render_template("home.html")


"""
Manage vehicles
"""


@app.route("/vehicles")
def show_vehicles():
    search = request.args.get("search", "").strip()
    vehicle_type_id = request.args.get("vehicle_type_id", type=int)
    status = request.args.get("status", "all")
    sort = request.args.get("sort", "plate")

    vehicles = get_vehicles(
        search=search, vehicle_type_id=vehicle_type_id, status=status, sort=sort
    )
    vehicle_types = get_vehicle_types()

    return render_template(
        "vehicles.html",
        vehicles=vehicles,
        vehicle_types=vehicle_types,
        search=search,
        vehicle_type_id=vehicle_type_id,
        status=status,
        sort=sort,
    )


@app.route("/vehicles/new", methods=["GET", "POST"])
def create_vehicle_html():

    if request.method == "POST":
        plate_number = request.form["plate_number"].strip().upper()
        vehicle_type_id = int(request.form["vehicle_type_id"])
        vehicle_types = get_vehicle_types()

        if not plate_number:
            error = "Plate number cannot be empty"
            return render_template(
                "vehicles_form.html", vehicle_types=vehicle_types, error=error
            ), 400

        try:
            create_vehicle(plate_number, vehicle_type_id)
        except UniqueViolation:
            error = "Plate number already exists in the database"
            return render_template(
                "vehicles_form.html", vehicle_types=vehicle_types, error=error
            ), 400
        return redirect(url_for("show_vehicles"))

    vehicle_types = get_vehicle_types()
    return render_template("vehicles_form.html", vehicle_types=vehicle_types)


@app.route("/vehicles/<int:vehicle_id>/edit", methods=["GET", "POST"])
def update_vehicle_html(vehicle_id):
    vehicle = get_vehicle_by_id(vehicle_id)
    vehicle_types = get_vehicle_types()

    if not vehicle:
        abort(404)

    if request.method == "POST":
        plate_number = request.form["plate_number"].strip().upper()
        vehicle_type_id = int(request.form["vehicle_type_id"])

        if not plate_number:
            error = "Plate number cannot be empty"
            return render_template(
                "vehicle_edit.html",
                vehicle=vehicle,
                vehicle_types=vehicle_types,
                error=error,
            ), 400

        try:
            update_vehicle(plate_number, vehicle_type_id, vehicle_id)
        except UniqueViolation:
            error = "Plate number already exists in the database"
            return render_template(
                "vehicle_edit.html",
                vehicle=vehicle,
                vehicle_types=vehicle_types,
                error=error,
            ), 400
        return redirect(url_for("show_vehicles"))

    return render_template(
        "vehicle_edit.html", vehicle=vehicle, vehicle_types=vehicle_types
    )


@app.route("/vehicles/<int:vehicle_id>/deactivate", methods=["POST"])
def deactivate_vehicle_html(vehicle_id):
    deactivate_vehicle(vehicle_id)
    return redirect(url_for("show_vehicles"))


"""
Manage drivers
"""


@app.route("/drivers")
def show_drivers():
    first_name = request.args.get("first_name", "").strip()
    last_name = request.args.get("last_name", "").strip()
    license_number = request.args.get("license_number", "").strip()
    status = request.args.get("status", "all")
    sort = request.args.get("sort", "last_name")

    drivers = get_drivers(
        first_name=first_name,
        last_name=last_name,
        license_number=license_number,
        status=status,
        sort=sort,
    )

    return render_template(
        "drivers.html",
        drivers=drivers,
        first_name=first_name,
        last_name=last_name,
        license_number=license_number,
        status=status,
        sort=sort,
    )


@app.route("/drivers/new", methods=["GET", "POST"])
def create_driver_html():

    if request.method == "POST":
        first_name = request.form["first_name"].strip()
        last_name = request.form["last_name"].strip()
        license_number = request.form["license_number"].strip().upper()
        phone = request.form["phone"].strip() or None
        error_license = license_error(license_number)
        error_phone = phone_error(phone)

        if not first_name or not last_name:
            error = "First name and last name cannot be empty"
            return render_template("drivers_form.html", error=error), 400
        if not license_number:
            error = "License number cannot be empty"
            return render_template("drivers_form.html", error=error), 400
        if error_license:
            return render_template("drivers_form.html", error=error_license), 400
        if error_phone:
            return render_template("drivers_form.html", error=error_phone), 400

        try:
            create_driver(first_name, last_name, license_number, phone)
        except UniqueViolation:
            error = "This license number already exists in the database"
            return render_template("drivers_form.html", error=error), 400
        return redirect(url_for("show_drivers"))

    return render_template("drivers_form.html")


@app.route("/drivers/<int:driver_id>/edit", methods=["GET", "POST"])
def update_driver_html(driver_id):
    driver = get_driver_by_id(driver_id)

    if not driver:
        abort(404)

    if request.method == "POST":
        first_name = request.form["first_name"].strip()
        last_name = request.form["last_name"].strip()
        license_number = request.form["license_number"].strip().upper()
        phone = request.form["phone"].strip() or None
        error_license = license_error(license_number)
        error_phone = phone_error(phone)

        if not first_name or not last_name:
            error = "First name and last name cannot be empty"
            return render_template(
                "driver_edit.html",
                driver=driver,
                error=error,
            ), 400
        if not license_number:
            error = "License number cannot be empty"
            return render_template(
                "driver_edit.html",
                driver=driver,
                error=error,
            ), 400
        if error_license:
            return render_template(
                "driver_edit.html",
                driver=driver,
                error=error_license,
            ), 400
        if error_phone:
            return render_template(
                "driver_edit.html",
                driver=driver,
                error=error_phone,
            ), 400

        try:
            update_driver(first_name, last_name, license_number, phone, driver_id)
        except UniqueViolation:
            error = "License number already exists in the database"
            return render_template(
                "driver_edit.html",
                driver=driver,
                error=error,
            ), 400
        return redirect(url_for("show_drivers"))

    return render_template("driver_edit.html", driver=driver)


@app.route("/drivers/<int:driver_id>/deactivate", methods=["POST"])
def deactivate_driver_html(driver_id):
    deactivate_driver(driver_id)
    return redirect(url_for("show_drivers"))


"""
Manage warehouses
"""


@app.route("/warehouses")
def show_warehouses():
    name = request.args.get("name", "").strip()
    city = request.args.get("city", "").strip()
    status = request.args.get("status", "all")
    sort = request.args.get("sort", "name")

    warehouses = get_warehouses(
        name=name,
        city=city,
        status=status,
        sort=sort,
    )

    return render_template(
        "warehouses.html",
        warehouses=warehouses,
        name=name,
        city=city,
        status=status,
        sort=sort,
    )


@app.route("/warehouses/new", methods=["GET", "POST"])
def create_warehouse_html():

    if request.method == "POST":
        name = request.form["name"].strip()
        street = request.form["street"].strip()
        postal_code = request.form["postal_code"].strip().upper()
        city = request.form["city"].strip()
        province = request.form["province"].strip() or None
        country_code = request.form["country_code"]
        countries = get_countries()

        if not name or not street or not postal_code or not city or not country_code:
            error = "Name, street, postal code, city and country cannot be empty"
            return render_template(
                "warehouses_form.html", countries=countries, error=error
            ), 400

        try:
            create_warehouse(name, street, postal_code, city, province, country_code)
        except ForeignKeyViolation:
            error = "Please choose a country from the list"
            return render_template(
                "warehouses_form.html", countries=countries, error=error
            ), 400
        return redirect(url_for("show_warehouses"))

    countries = get_countries()
    return render_template("warehouses_form.html", countries=countries)


@app.route("/warehouses/<int:warehouse_id>/edit", methods=["GET", "POST"])
def update_warehouse_html(warehouse_id):
    warehouse = get_warehouse_by_id(warehouse_id)
    countries = get_countries()

    if not warehouse:
        abort(404)

    if request.method == "POST":
        name = request.form["name"].strip()
        street = request.form["street"].strip()
        postal_code = request.form["postal_code"].strip().upper()
        city = request.form["city"].strip()
        province = request.form["province"].strip() or None
        country_code = request.form["country_code"]

        if not name or not street or not postal_code or not city or not country_code:
            error = "Name, street, postal code, city and country cannot be empty"
            return render_template(
                "warehouse_edit.html",
                warehouse=warehouse,
                countries=countries,
                error=error,
            ), 400

        try:
            update_warehouse(
                name, street, postal_code, city, province, country_code, warehouse_id
            )
        except ForeignKeyViolation:
            error = "Please choose a country from the list"
            return render_template(
                "warehouse_edit.html",
                warehouse=warehouse,
                countries=countries,
                error=error,
            ), 400
        return redirect(url_for("show_warehouses"))

    return render_template(
        "warehouse_edit.html", warehouse=warehouse, countries=countries
    )


@app.route("/warehouses/<int:warehouse_id>/deactivate", methods=["POST"])
def deactivate_warehouse_html(warehouse_id):
    deactivate_warehouse(warehouse_id)
    return redirect(url_for("show_warehouses"))


"""
Manage parties
"""


@app.route("/parties")
def show_parties():
    name = request.args.get("name", "").strip()
    tax_id = request.args.get("tax_id", "").strip().upper()
    status = request.args.get("status", "all")
    sort = request.args.get("sort", "newest")

    parties = get_parties(name=name, tax_id=tax_id, status=status, sort=sort)

    return render_template(
        "parties.html",
        parties=parties,
        name=name,
        tax_id=tax_id,
        status=status,
        sort=sort,
    )


@app.route("/parties/new", methods=["GET", "POST"])
def create_party_html():

    if request.method == "POST":
        company_name = request.form["company_name"].strip() or None
        first_name = request.form["first_name"].strip() or None
        last_name = request.form["last_name"].strip() or None
        vat_number = request.form["vat_number"].strip().upper() or None
        tax_id = request.form["tax_id"].strip().upper() or None
        phone = request.form["phone"].strip() or None
        email = request.form["email"].strip() or None
        error_phone = phone_error(phone)
        error_email = email_error(email)

        if (not first_name or not last_name) and not company_name:
            error = "Fill in either company name or first name and last name"
            return render_template("parties_form.html", error=error), 400
        if (first_name and not last_name) or (last_name and not first_name):
            error = "Cannot fill first name or last name without filling them both"
            return render_template("parties_form.html", error=error), 400
        if company_name and (not vat_number and not tax_id):
            error = "Company cannot be without VAT number or tax ID"
            return render_template("parties_form.html", error=error), 400
        if vat_number and not company_name:
            error = "A VAT number belongs to a company: fill in the company name"
            return render_template("parties_form.html", error=error), 400
        if error_phone:
            return render_template("parties_form.html", error=error_phone), 400
        if error_email:
            return render_template("parties_form.html", error=error_email), 400

        try:
            create_party(
                company_name,
                first_name,
                last_name,
                vat_number,
                tax_id,
                phone,
                email,
            )
        except UniqueViolation:
            error = "This VAT number already exists in the database"
            return render_template("parties_form.html", error=error), 400
        return redirect(url_for("show_parties"))

    return render_template("parties_form.html")


@app.route("/parties/<int:party_id>/edit", methods=["GET", "POST"])
def update_party_html(party_id):
    party = get_party_by_id(party_id)

    if not party:
        abort(404)

    if request.method == "POST":
        company_name = request.form["company_name"].strip() or None
        first_name = request.form["first_name"].strip() or None
        last_name = request.form["last_name"].strip() or None
        vat_number = request.form["vat_number"].strip().upper() or None
        tax_id = request.form["tax_id"].strip().upper() or None
        phone = request.form["phone"].strip() or None
        email = request.form["email"].strip() or None
        error_phone = phone_error(phone)
        error_email = email_error(email)

        if (not first_name or not last_name) and not company_name:
            error = "Fill in either company name or first name and last name"
            return render_template("party_edit.html", party=party, error=error), 400
        if (first_name and not last_name) or (last_name and not first_name):
            error = "Cannot fill first name or last name without filling them both"
            return render_template("party_edit.html", party=party, error=error), 400
        if company_name and (not vat_number and not tax_id):
            error = "Company cannot be without VAT number or tax ID"
            return render_template("party_edit.html", party=party, error=error), 400
        if vat_number and not company_name:
            error = "A VAT number belongs to a company: fill in the company name"
            return render_template("party_edit.html", party=party, error=error), 400
        if error_phone:
            return render_template(
                "party_edit.html", party=party, error=error_phone
            ), 400
        if error_email:
            return render_template(
                "party_edit.html", party=party, error=error_email
            ), 400

        try:
            update_party(
                company_name,
                first_name,
                last_name,
                vat_number,
                tax_id,
                phone,
                email,
                party_id,
            )
        except UniqueViolation:
            error = "This VAT number already exists in the database"
            return render_template("party_edit.html", party=party, error=error), 400
        return redirect(url_for("show_parties"))

    return render_template("party_edit.html", party=party)


@app.route("/parties/<int:party_id>/deactivate", methods=["POST"])
def deactivate_party_html(party_id):
    deactivate_party(party_id)
    return redirect(url_for("show_parties"))
