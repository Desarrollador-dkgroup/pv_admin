"use client";

import "leaflet/dist/leaflet.css";
import { useState } from "react";
import { isInPanama } from "@/lib/panel-location";
import { useLocationMap, type Point } from "./use-location-map";

type Props = { latitude?: unknown; longitude?: unknown };

// Selector del punto exacto del local: se toca el mapa o se arrastra el marcador.
export function LocationPicker({ latitude, longitude }: Props) {
  const [point, setPoint] = useState<Point | null>(() =>
    typeof latitude === "number" && typeof longitude === "number"
      ? { latitude, longitude }
      : null);
  const [message, setMessage] = useState("");
  const { containerRef, centerOn } = useLocationMap(point, (next) => choose(next));

  function choose(next: Point) {
    if (!isInPanama(next.latitude, next.longitude)) {
      setMessage("Ese punto está fuera de Panamá.");
      return;
    }
    setMessage("");
    setPoint(next);
  }

  function useMyPosition() {
    if (!navigator.geolocation) {
      setMessage("Este navegador no permite usar la ubicación.");
      return;
    }
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        const next = { latitude: coords.latitude, longitude: coords.longitude };
        choose(next);
        if (isInPanama(next.latitude, next.longitude)) centerOn(next);
      },
      () => setMessage("No pudimos obtener tu ubicación. Toca el mapa para marcarla."),
      { enableHighAccuracy: true, timeout: 10000 },
    );
  }

  return (
    <section className="destination-block">
      <h3>Punto exacto en el mapa</h3>
      <p className="muted">
        Toca el mapa donde está la entrada del local. Puedes arrastrar el marcador para ajustarlo.
      </p>
      <div
        ref={containerRef}
        style={{ height: 320, borderRadius: 14, overflow: "hidden", isolation: "isolate" }}
      />
      <input type="hidden" name="latitude" value={point?.latitude ?? ""} />
      <input type="hidden" name="longitude" value={point?.longitude ?? ""} />
      <p className="muted" role="status">
        {message || (point
          ? `Punto marcado: ${point.latitude.toFixed(6)}, ${point.longitude.toFixed(6)}`
          : "Todavía no hay un punto marcado.")}
      </p>
      <button type="button" className="button secondary small" onClick={useMyPosition}>
        Usar mi ubicación actual
      </button>
      {point && (
        <button type="button" className="button quiet" onClick={() => setPoint(null)}>
          Quitar punto
        </button>
      )}
    </section>
  );
}
