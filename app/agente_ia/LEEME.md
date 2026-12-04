# FarmIA: guía de configuración

## Estado actual (ya configurado el 30/11/2026)
- Instancia: https://farmaexpress.app.n8n.cloud (prueba de 14 días, US$ 2 de créditos de IA incluidos).
- Workflow publicado: "FarmIA - Asistente FarmaExpress" (versión v2).
- Enlace del chat público (para el docente): https://farmaexpress.app.n8n.cloud/webhook/ab54a0b5-8257-41ac-aa57-19c25bfdf6a3/chat
- Webhook de la app (ya pegado en assistant_config.dart): https://farmaexpress.app.n8n.cloud/webhook/farmia
- Al vencer la prueba, la instancia se elimina: guardar antes las capturas y el JSON.

Contenido de esta carpeta:
- farmia_workflow_n8n.json: workflow para importar en n8n.
- prompt_maestro.md: instrucciones completas del agente (entregable).
- base_conocimientos.md: base de conocimientos autorizada (entregable).
- casos_de_prueba.md: matriz de 5 pruebas para completar (entregable).

## 1. Crear la cuenta y la prueba
1. Entra a n8n.io y crea una cuenta en n8n Cloud (prueba gratuita de 14 días, sin tarjeta).
2. Actívala cerca de la fecha de la exposición: al terminar la prueba se borra el espacio de trabajo.

## 2. Importar el workflow
1. En n8n: Workflows > Create > menú (…) > Import from file > elige farmia_workflow_n8n.json.
2. Abre el nodo "Modelo de lenguaje" y en Credential elige "Use Gateway credits" (incluidos en la prueba). Deja el modelo gpt-4o-mini u otro económico.
   - Si se acaban los créditos: crea una API key gratuita en Google AI Studio, reemplaza el nodo por "Google Gemini Chat Model", selecciona esa credencial y conéctalo a FarmIA como modelo.
3. Guarda el workflow y actívalo (interruptor Active/Publish arriba a la derecha).

## 3. Enlace de acceso (chat público)
1. Abre el nodo "Chat público" y copia la Chat URL (producción).
2. Ese es el enlace que se entrega al docente: abre el chat de FarmIA en el navegador.

## 4. Conectar la app FarmaExpress
1. Abre el nodo "Entrada app" y copia la Production URL (termina en /webhook/farmia).
2. Pégala en la app, en lib/assistant/assistant_config.dart (constante farmiaWebhookUrl).
3. Genera el APK de nuevo: flutter build apk --release.

## 5. Probar desde PowerShell (opcional)
Invoke-RestMethod -Method Post -Uri "PEGA_AQUI_LA_URL" -ContentType "application/json" -Body '{"mensaje":"Tengo 28 años y dolor de cabeza","sessionId":"prueba1"}'

## 6. Evidencias
- En n8n, la pestaña Executions guarda cada consulta con su entrada y salida: toma capturas para el informe.
- Completa casos_de_prueba.md con las respuestas obtenidas.

## Si algo falla
- Error de llaves o variables en el prompt: el nodo AI Agent no acepta { } en el mensaje de sistema; el JSON importado ya lo evita.
- "No webhook" o 404 en la app: el workflow debe estar activo y la URL debe ser la de producción, no la de prueba.
- Algún nodo marcado en rojo al importar: ábrelo y vuelve a seleccionar la credencial o el modelo.
