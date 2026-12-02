-- Las fotos que sube el panel no son ilustrativas por defecto: el formulario no tiene
-- control para esta marca, así que el valor por defecto decide. Solo afecta a filas nuevas;
-- los sitios que ya existen conservan su valor.
-- Idempotente: se puede volver a ejecutar.
ALTER TABLE public.tourist_sites
  ALTER COLUMN photo_is_illustrative SET DEFAULT false;
