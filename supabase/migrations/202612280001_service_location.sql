BEGIN;

-- Punto exacto del local para el mapa del sitio público.
ALTER TABLE public.services
  ADD COLUMN IF NOT EXISTS latitude double precision,
  ADD COLUMN IF NOT EXISTS longitude double precision;

-- O van las dos coordenadas o ninguna, y el punto debe caer dentro de Panamá.
ALTER TABLE public.services DROP CONSTRAINT IF EXISTS services_location_check;
ALTER TABLE public.services ADD CONSTRAINT services_location_check CHECK (
  (latitude IS NULL AND longitude IS NULL)
  OR (
    latitude IS NOT NULL AND longitude IS NOT NULL
    AND latitude BETWEEN 7.0 AND 9.8
    AND longitude BETWEEN -83.1 AND -77.1
  )
);

-- Punto inicial para las fichas que ya tienen un mapa insertado de Google
-- (!2d = longitud, !3d = latitud). Es aproximado: el local puede moverlo.
WITH embebidos AS (
  SELECT id,
    substring(maps_embed_url FROM '!3d(-?[0-9]+\.?[0-9]*)')::double precision AS lat,
    substring(maps_embed_url FROM '!2d(-?[0-9]+\.?[0-9]*)')::double precision AS lng
  FROM public.services
  WHERE latitude IS NULL AND maps_embed_url IS NOT NULL
)
UPDATE public.services AS s
SET latitude = e.lat, longitude = e.lng
FROM embebidos AS e
WHERE s.id = e.id
  AND e.lat BETWEEN 7.0 AND 9.8
  AND e.lng BETWEEN -83.1 AND -77.1;

COMMIT;
