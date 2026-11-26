from datetime import datetime, timezone
from flask_sqlalchemy import SQLAlchemy

db = SQLAlchemy()


class Receta(db.Model):
    __tablename__ = "recetas"

    id = db.Column(db.Integer, primary_key=True)
    estado = db.Column(db.String(40), nullable=False, default="PENDIENTE_REVISION", index=True)
    archivo = db.Column(db.String(255), nullable=False)
    calidad = db.Column(db.JSON, nullable=False)
    validacion_visual = db.Column(db.JSON, nullable=False)
    ocr = db.Column(db.JSON, nullable=False)
    observacion_farmaceutico = db.Column(db.Text, nullable=True)
    creado_en = db.Column(db.DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)
    actualizado_en = db.Column(
        db.DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
    )

    def to_dict(self) -> dict:
        return {
            "id": self.id,
            "estado": self.estado,
            "imagen_url": f"/api/v1/recetas/imagenes/{self.archivo}",
            "calidad": self.calidad,
            "validacion_visual": self.validacion_visual,
            "ocr": self.ocr,
            "observacion_farmaceutico": self.observacion_farmaceutico,
            "creado_en": self.creado_en.isoformat(),
            "actualizado_en": self.actualizado_en.isoformat(),
        }