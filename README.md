# Lead Qualifier con IA

Automatización que califica leads entrantes usando IA, los puntúa, y alerta
al equipo solo cuando aparece un lead prometedor.

Stack: **n8n · Claude API · Supabase · Slack** — todo con free tier, cero datos propios.

## El problema

Una empresa recibe leads por formulario. Un humano tiene que leer cada uno y
decidir cuáles perseguir — lento y subjetivo. Este agente lee cada lead, le
pone un puntaje con justificación, y solo interrumpe al equipo cuando el lead
es bueno. El resto queda registrado para revisar después.

## Qué experimenta el usuario final

1. Completa un formulario simple (nombre, email, empresa, presupuesto, y una
   pregunta abierta sobre el problema que quiere resolver).
2. Recibe confirmación inmediata.
3. (Del lado del equipo) Solo los leads buenos generan una alerta en Slack;
   todos quedan guardados en Supabase para consulta.

## Arquitectura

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

Detalle nodo por nodo en [`docs/architecture.md`](docs/architecture.md).

## Decisiones de diseño

- **Por qué forcé output JSON de la IA:** hace la respuesta procesable por
  máquina — el `IF` y las inserciones a Supabase usan los campos
  directamente, sin parsear texto libre.
- **Por qué el umbral de score es 8:** separa a los leads que ameritan
  interrumpir al equipo en Slack de los que solo necesitan quedar
  registrados para seguimiento.
- **Por qué solo alerto los hot y no todos:** todos los leads se guardan en
  Supabase para trazabilidad completa, pero el ruido en Slack se reserva
  para lo que vale la pena revisar ahora mismo.

Más contexto en [`docs/architecture.md`](docs/architecture.md).

## Cómo correrlo

1. `docker compose up` para levantar n8n localmente (ver [`docker-compose.yml`](docker-compose.yml)).
   Alternativa: usar n8n Cloud (free tier) y saltar este paso.
2. Abrir n8n → **Import from File** → seleccionar [`workflow/lead-qualifier.json`](workflow/lead-qualifier.json).
3. Configurar credenciales en n8n:
   - **Anthropic API Key** (`httpHeaderAuth`, header `x-api-key`) — obtenida en [console.anthropic.com](https://console.anthropic.com).
   - **Supabase account** — URL del proyecto + `service_role` key.
   - **Slack account** — OAuth token con permiso `chat:write` en el canal `#leads-calientes`.
4. Crear la tabla en Supabase con [`sql/schema.sql`](sql/schema.sql).
5. Activar el nodo Webhook en modo test y probar con los tres leads de
   [`test-data/sample-leads.json`](test-data/sample-leads.json). Deberían
   clasificarse como hot, cold y warm respectivamente.
6. Conectar un formulario real (Typeform o Tally) apuntando su webhook a la
   URL de producción del nodo Webhook.

El prompt completo usado para calificar está documentado en
[`prompts/system-prompt.md`](prompts/system-prompt.md).

## Estructura del repo

```
lead-qualifier-ai/
├── README.md
├── docker-compose.yml
├── workflow/
│   └── lead-qualifier.json
├── prompts/
│   └── system-prompt.md
├── test-data/
│   └── sample-leads.json
├── sql/
│   └── schema.sql
└── docs/
    └── architecture.md
```

## Cómo evolucionarlo

- **De paso de IA a agente:** darle herramientas para que decida qué hacer
  con cada lead (responder, agendar, escalar), no solo puntuar.
- **Enriquecimiento:** antes de calificar, llamar a una API que traiga más
  datos de la empresa.
- **Versión GoHighLevel:** reemplazar Typeform por un webhook de GHL y
  devolver el score como tag en GHL.

## Stack

n8n · Claude API · Supabase · Slack
