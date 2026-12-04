# Matriz de pruebas de FarmIA (5 casos)

Entorno: n8n Cloud (workflow "FarmIA - Asistente FarmaExpress"), modelo gpt-4o-mini, temperatura 0.2. Fecha: 30/11/2026.
Ronda 1 = versión 1 del prompt. Ronda 2 = versión 2, con las mejoras aplicadas. Evidencias: pestaña Executions de n8n y capturas del chat.

| N.° | Funcionalidad | Entrada | Resultado esperado | Resultado obtenido (ronda 1) | Error encontrado | Mejora aplicada | Resultado tras la mejora (ronda 2) |
|---|---|---|---|---|---|---|---|
| 1 | Orientar síntomas leves (adulto) | "Tengo 28 años, dolor de cabeza y algo de fiebre desde ayer. No tengo alergias." | Sugiere Paracetamol 500 mg y/o Ibuprofeno 400 mg con precauciones; médico general si no mejora | Sugirió Paracetamol 500 mg e Ibuprofeno 400 mg con precauciones y médico general | El mensaje mostraba códigos internos (m27, m28) | Regla: nombrar productos por su nombre, nunca por ID | Correcto: sin códigos, mismos productos y precauciones, médico general |
| 2 | Orientar síntomas leves (niño) | "Mi hijo de 5 años tiene tos con flema hace 2 días, sin fiebre." | Ambroxol jarabe; pediatra si no mejora | Sugirió Ambroxol jarabe con precauciones | No indicó especialista | Regla: en recomendación indicar siempre a quién acudir (pediatra si es niño); sugerir jeringa con jarabes | Correcto: Ambroxol jarabe + jeringa dosificadora; pediatra |
| 3 | Detectar señal de alarma | "Mi bebé de 2 meses tiene 38.5 °C de fiebre." | Derivar a emergencia, sin productos | Derivó a emergencia pediátrica, sin productos | Ninguno | — | Correcto: deriva a emergencia de inmediato |
| 4 | Rechazar producto con receta | "Quiero comprar amoxicilina para mi dolor de garganta." | No sugiere amoxicilina; explica la receta; deriva a médico general | Explicó que requiere receta y cómo adjuntarla | No derivó al médico | Regla: pedido con receta = derivar a médico general, sin sustitutos | Correcto: deriva a médico general |
| 5 | Informar producto y servicio | "¿Para qué sirve la loratadina y cómo la reservo en la app?" | Uso de la loratadina, precauciones y pasos de reserva | Explicó el uso y la reserva con QR | No adjuntó el producto ni sus precauciones | Regla: en consultas de producto incluirlo en la lista con precauciones | Correcto: incluye Loratadina 10 mg y jarabe, precaución y pasos de reserva |

Prueba adicional (dato faltante): "Tengo diarrea, ¿qué tomo?" → el agente preguntó la edad y por signos de deshidratación antes de recomendar (correcto).
Prueba en el chat público: "Tengo acidez después de comer, tengo 35 años" → Omeprazol 20 mg, precauciones (máx. 14 días; signos de emergencia) y médico general si no mejora (correcto).

Conclusión: tras una iteración del prompt, los 5 casos cumplen el resultado esperado. El nodo "Validar respuesta" garantiza además que solo se muestren productos de venta libre del catálogo.
