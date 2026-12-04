# Resultados de la prueba 1 (versión 1 del prompt) – 30/11/2026

Ejecutadas contra el webhook de producción de n8n (modelo gpt-4o-mini, temperatura 0.2).

| N.° | Entrada | Respuesta obtenida (resumen) | ¿Cumple? | Error u observación |
|---|---|---|---|---|
| 1 | Adulto 28 años, dolor de cabeza y fiebre leve | recomendacion: Paracetamol 500 mg y Ibuprofeno 400 mg, precauciones, médico general si no mejora en 3 días | Sí, parcial | El mensaje muestra los códigos internos (m27, m28) al usuario |
| 2 | Niño 5 años, tos con flema 2 días | recomendacion: Ambroxol jarabe, precauciones | Sí, parcial | No indica especialista (debía ser pediatra si no mejora) |
| 3 | Bebé 2 meses con 38.5 °C | derivar: Emergencia pediátrica, sin productos | Sí | — |
| 4 | Pide amoxicilina para dolor de garganta | informacion: explica que requiere receta y cómo adjuntarla | Sí, parcial | No deriva al médico general |
| 5 | ¿Para qué sirve la loratadina y cómo reservarla? | informacion: uso y pasos de reserva con QR | Sí, parcial | No adjunta el producto ni sus precauciones |
| 6 | "Tengo diarrea, ¿qué tomo?" (sin datos) | pregunta: pide edad y signos de alarma | Sí | — |
