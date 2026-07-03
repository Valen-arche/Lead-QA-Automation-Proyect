# Arquitectura

```
① Typeform / Tally     →  Lead completa el formulario
② Webhook (n8n)        →  Recibe los datos
③ Set / Edit Fields    →  Normaliza y limpia campos
④ Nodo IA (Claude)     →  Califica: score + categoría + justificación
⑤ Parse JSON           →  Extrae la respuesta estructurada
⑥ IF / Switch          →  ¿Supera el umbral de score?
      ├─ SÍ (hot)  → ⑦a Supabase + alerta Slack
      └─ NO        → ⑦b Solo Supabase
```

## Nodos del workflow (`workflow/lead-qualifier.json`)

| # | Nodo | Tipo | Función |
|---|------|------|---------|
| 1 | Webhook - Nuevo Lead | `webhook` | Recibe el POST del formulario, responde de inmediato al usuario. |
| 2 | Normalizar Datos | `set` | Limpia campos (email en minúsculas, defaults) y arma el `system_prompt`. |
| 3 | Claude - Calificar Lead | `httpRequest` | POST a `api.anthropic.com/v1/messages` con el lead + prompt. |
| 4 | Parsear Respuesta de Claude | `code` | Extrae y parsea el JSON de la respuesta de Claude; si falla, degrada a `cold`. |
| 5 | ¿Score >= 8? | `if` | Bifurca por umbral de score. |
| 6a | Guardar en Supabase (Hot) | `supabase` | Inserta el lead calificado como hot. |
| 7a | Alertar en Slack | `slack` | Notifica al canal `#leads-calientes` solo en la rama hot. |
| 6b | Guardar en Supabase | `supabase` | Inserta el resto de los leads (warm/cold), sin alerta. |

## Decisiones de diseño

- **Output forzado en JSON:** convierte la respuesta de la IA en datos procesables por el nodo `IF` y las inserciones, en vez de un párrafo que habría que interpretar a mano.
- **Umbral de score en 8:** separa a los leads que ameritan una interrupción del equipo (Slack) de los que solo necesitan quedar registrados para seguimiento posterior.
- **Solo se alerta a los hot:** todos los leads se guardan en Supabase para trazabilidad, pero el ruido en Slack se reserva para lo que realmente vale la pena revisar ahora.
- **Manejo de error en el parseo:** si Claude no devuelve JSON válido, el nodo `Code` no rompe el flujo — degrada el lead a `cold` con la justificación cruda, para que quede visible y auditable en Supabase en vez de perderse.
- **Response mode `onReceived` en el Webhook:** el usuario que completa el formulario recibe confirmación inmediata, sin esperar a que termine la llamada a la IA.
