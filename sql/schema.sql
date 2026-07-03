-- Lead Qualifier con IA — esquema de Supabase
-- Ejecutar en el SQL editor de Supabase (o via `supabase db push`)

create table leads (
  id bigint generated always as identity primary key,
  created_at timestamptz default now(),
  nombre text,
  email text,
  empresa text,
  tamano_empresa text,
  presupuesto text,
  problema text,
  score smallint,
  categoria text,
  justificacion text
);

-- Índice útil para filtrar rápido por categoría en el dashboard
create index leads_categoria_idx on leads (categoria);
