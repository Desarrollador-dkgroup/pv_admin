BEGIN;

-- Puntos APROXIMADOS solo para las fichas de demostración (slug demo-*), para probar el mapa.
-- No son ubicaciones reales. Para quitarlos: latitude = NULL, longitude = NULL en demo-*.

-- 1) Hoteles cuyo nombre indica la zona.
WITH zonas(nombre, lat, lng) AS (
  VALUES
    ('Amador Marina Hotel', 8.9385, -79.5500),
    ('Casa Clayton Boutique', 9.0005, -79.5790),
    ('Costa del Este Grand', 9.0105, -79.4705),
    ('Hotel Casco Real', 8.9525, -79.5352),
    ('Isla Taboga Beach Resort', 8.7940, -79.5555),
    ('Pearl Islands Lodge', 8.6280, -79.0350),
    ('Playa Bonita Resort & Club', 8.9150, -79.5960)
)
UPDATE public.services AS s
SET latitude = z.lat, longitude = z.lng
FROM zonas AS z
WHERE s.slug LIKE 'demo-%' AND s.latitude IS NULL
  AND s.category_id = 'hospedaje' AND s.name = z.nombre;

-- 2) Los demás, repartidos en barrios de la ciudad con un desplazamiento de hasta 200 m.
--    Los restaurantes dentro de un hotel se colocan después, junto a su hotel.
WITH barrios(n, lat, lng) AS (
  VALUES
    (0, 8.9875, -79.5265), (1, 8.9850, -79.5200), (2, 8.9805, -79.5270),
    (3, 8.9915, -79.5070), (4, 9.0100, -79.5330), (5, 9.0350, -79.5350),
    (6, 8.9685, -79.5365), (7, 9.0110, -79.4710)
),
pendientes AS (
  SELECT id,
    (row_number() OVER (ORDER BY slug) - 1) % 8 AS n,
    hashtext(slug) AS h1,
    hashtext(slug || 'x') AS h2
  FROM public.services
  WHERE slug LIKE 'demo-%' AND latitude IS NULL
    AND coalesce(address, '') NOT LIKE 'Dentro de %'
)
UPDATE public.services AS s
SET latitude = b.lat + (p.h1 % 1000) * 0.000002,
    longitude = b.lng + (p.h2 % 1000) * 0.000002
FROM pendientes AS p
JOIN barrios AS b ON b.n = p.n
WHERE s.id = p.id;

-- 3) Restaurantes dentro de un hotel: a unos 30 m del punto del hotel.
UPDATE public.services AS s
SET latitude = h.latitude + 0.0002, longitude = h.longitude + 0.0002
FROM public.services AS h
WHERE s.slug LIKE 'demo-%' AND s.latitude IS NULL
  AND h.category_id = 'hospedaje' AND h.latitude IS NOT NULL
  AND s.address = 'Dentro de ' || h.name || ', Panamá';

COMMIT;
