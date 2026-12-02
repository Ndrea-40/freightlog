from flask import Flask, render_template, request

from repositories.lookup import get_vehicle_types
from repositories.vehicles import get_vehicles

app = Flask(__name__)


@app.route("/")
def home_page():
    return "freightlog is running"


@app.route("/vehicles")
def show_vehicles():
    search = request.args.get("search", "").strip()
    vehicle_type_id = request.args.get("vehicle_type_id", type=int)
    status = request.args.get("status", "active")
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
