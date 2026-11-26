from flask import Blueprint, render_template

demo_ui_bp = Blueprint("demo_ui", __name__)


@demo_ui_bp.route("/")
def vista_subir():
    return render_template("subir.html")


@demo_ui_bp.route("/farmaceutico")
def vista_farmaceutico():
    return render_template("farmaceutico.html")