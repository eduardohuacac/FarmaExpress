import os
os.environ["KMP_DUPLICATE_LIB_OK"] = "TRUE"

import torch   # Debe cargarse antes que paddle en Windows
import paddle
from app import create_app

app = create_app()

if __name__ == "__main__":
    host = os.getenv("HOST", "0.0.0.0")
    port = int(os.getenv("PORT", "5000"))

    if app.config["DEBUG"]:
        app.run(host=host, port=port, debug=True, use_reloader=False)
    else:
        from waitress import serve
        print(f"Servidor Waitress activo en http://{host}:{port}")
        serve(app, host=host, port=port)