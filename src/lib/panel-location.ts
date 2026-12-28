// Límites de Panamá; coinciden con la restricción services_location_check de la base.
export const PANAMA_BOUNDS = { south: 7.0, north: 9.8, west: -83.1, east: -77.1 };

export type ServiceLocation = { latitude: number | null; longitude: number | null };

export function isInPanama(latitude: number, longitude: number) {
  return latitude >= PANAMA_BOUNDS.south && latitude <= PANAMA_BOUNDS.north
    && longitude >= PANAMA_BOUNDS.west && longitude <= PANAMA_BOUNDS.east;
}

// Lee el punto del formulario. Devuelve {} si el formulario no lo envía (no se toca),
// ambos en null si se quitó el punto, o null si las coordenadas no son válidas.
export function readLocation(formData: FormData): ServiceLocation | Record<string, never> | null {
  if (!formData.has("latitude")) return {};
  const rawLat = String(formData.get("latitude") ?? "").trim();
  const rawLng = String(formData.get("longitude") ?? "").trim();
  if (!rawLat && !rawLng) return { latitude: null, longitude: null };
  const latitude = Number(rawLat);
  const longitude = Number(rawLng);
  if (!rawLat || !rawLng || !isInPanama(latitude, longitude)) return null;
  return { latitude, longitude };
}
