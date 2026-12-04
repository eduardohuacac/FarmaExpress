# Servidor de recetas FarmaExpress (OpenCV + YOLO + PaddleOCR)

Basado en el prototipo de pre-validación de recetas del equipo, con ajustes:
filtro de nitidez sobre la imagen reducida, OCR en CPU (oneDNN desactivado) y
`paddlepaddle` en las dependencias.

## Requisitos
- Windows 10/11, Python 3.11 a 3.13 (marcar "Add python.exe to PATH" al instalar).
- Internet la primera vez (descarga dependencias y modelos de lectura).

## Instalación (una sola vez)
1. Doble clic en `instalar.bat` (tarda varios minutos).

## Uso
1. Conecta la PC y el celular a la misma red (lo más seguro: el punto de acceso del celular).
2. Doble clic en `iniciar_servidor.bat`. Muestra la IP de la PC (IPv4 del Wi-Fi).
3. Si Windows pregunta por el firewall, permite el acceso a Python.
4. En el celular, abre `http://IP-DE-LA-PC:5000/api/v1/health`: debe decir "ONLINE".
5. En la app: carrito con un producto con receta > "Continuar: adjuntar receta" >
   ícono de red (arriba a la derecha) > escribe `http://IP-DE-LA-PC:5000`.

Panel del farmacéutico en la PC: http://localhost:5000/farmaceutico
