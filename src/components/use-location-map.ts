"use client";

import type { Map as LeafletMap, Marker } from "leaflet";
import { useEffect, useRef, useState } from "react";

export type Point = { latitude: number; longitude: number };

const PANAMA_CENTER: [number, number] = [8.55, -80.1];
const PIN = `<span style="display:block;width:22px;height:22px;border-radius:50% 50% 50% 0;
  transform:rotate(-45deg);background:#cd2e4c;border:3px solid #fff;
  box-shadow:0 2px 6px rgba(0,0,0,.35)"></span>`;

// Crea el mapa de Leaflet (solo en el navegador) y mantiene el marcador en el punto dado.
export function useLocationMap(point: Point | null, onPick: (point: Point) => void) {
  const containerRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<LeafletMap | null>(null);
  const markerRef = useRef<Marker | null>(null);
  const pickRef = useRef(onPick);
  const initialRef = useRef(point);
  const [ready, setReady] = useState(false);

  useEffect(() => {
    pickRef.current = onPick;
  });

  useEffect(() => {
    let cancelled = false;
    import("leaflet").then((L) => {
      if (cancelled || !containerRef.current) return;
      const start = initialRef.current;
      const map = L.map(containerRef.current).setView(
        start ? [start.latitude, start.longitude] : PANAMA_CENTER, start ? 16 : 7);
      L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
        maxZoom: 19,
        attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
      }).addTo(map);
      map.on("click", ({ latlng }) =>
        pickRef.current({ latitude: latlng.lat, longitude: latlng.lng }));
      mapRef.current = map;
      setReady(true);
    });
    return () => {
      cancelled = true;
      mapRef.current?.remove();
      mapRef.current = null;
      markerRef.current = null;
    };
  }, []);

  useEffect(() => {
    if (!ready) return;
    import("leaflet").then((L) => {
      const map = mapRef.current;
      if (!map) return;
      markerRef.current?.remove();
      markerRef.current = null;
      if (!point) return;
      const icon = L.divIcon(
        { html: PIN, className: "", iconSize: [28, 28], iconAnchor: [14, 28] });
      const marker = L.marker([point.latitude, point.longitude], { icon, draggable: true });
      marker.on("dragend", () => {
        const { lat, lng } = marker.getLatLng();
        pickRef.current({ latitude: lat, longitude: lng });
        // Si el destino no es válido, el marcador vuelve al último punto aceptado.
        marker.setLatLng([point.latitude, point.longitude]);
      });
      markerRef.current = marker.addTo(map);
    });
  }, [point, ready]);

  function centerOn(next: Point) {
    mapRef.current?.setView([next.latitude, next.longitude], 17);
  }

  return { containerRef, centerOn };
}
