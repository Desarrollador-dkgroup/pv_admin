-- Evidencia de cada reserva para responder contracargos: cobros de PagueloFacil, notificaciones
-- recibidas y bitácora de eventos. Las notificaciones y la bitácora son de solo inserción: un
-- trigger impide editarlas o borrarlas. Idempotente: se puede volver a ejecutar.

-- Estado actual de cada cobro. Se actualiza cuando llega una notificación nueva.
CREATE TABLE IF NOT EXISTS public.reservation_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id uuid NOT NULL REFERENCES public.reservations(id) ON DELETE RESTRICT,
  provider text NOT NULL DEFAULT 'paguelofacil' CHECK (provider = 'paguelofacil'),
  provider_operation_code text NOT NULL CHECK (btrim(provider_operation_code) <> ''),
  kind text NOT NULL CHECK (kind IN ('payment', 'refund', 'chargeback')),
  status text NOT NULL CHECK (btrim(status) <> ''),
  amount_cents bigint NOT NULL CHECK (amount_cents >= 0),
  currency text NOT NULL DEFAULT 'USD' CHECK (currency = 'USD'),
  card_brand text,
  card_last4 text CHECK (card_last4 IS NULL OR card_last4 ~ '^[0-9]{4}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT reservation_payments_operation_key UNIQUE (provider, provider_operation_code)
);

CREATE INDEX IF NOT EXISTS reservation_payments_reservation_idx
  ON public.reservation_payments (reservation_id);

-- Cada notificación del webhook tal como llegó, sin modificar.
CREATE TABLE IF NOT EXISTS public.payment_webhook_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  provider text NOT NULL DEFAULT 'paguelofacil' CHECK (provider = 'paguelofacil'),
  reservation_id uuid REFERENCES public.reservations(id) ON DELETE RESTRICT,
  provider_operation_code text,
  operation_type text,
  payload jsonb NOT NULL,
  received_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS payment_webhook_events_reservation_idx
  ON public.payment_webhook_events (reservation_id);

-- Bitácora de hechos de la reserva: términos aceptados, confirmación enviada, decisiones del hotel,
-- validación de llegada y cancelaciones. Cada fila guarda quién lo hizo y cuándo.
CREATE TABLE IF NOT EXISTS public.reservation_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id uuid NOT NULL REFERENCES public.reservations(id) ON DELETE RESTRICT,
  event_type text NOT NULL CHECK (event_type IN (
    'terms_accepted',
    'confirmation_sent',
    'hotel_accepted',
    'hotel_declined',
    'checkin_validated',
    'cancelled',
    'payment_recorded'
  )),
  actor text NOT NULL CHECK (actor IN ('guest', 'hotel', 'system', 'admin')),
  client_ip inet,
  user_agent text CHECK (user_agent IS NULL OR length(user_agent) <= 500),
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  occurred_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS reservation_events_reservation_idx
  ON public.reservation_events (reservation_id, occurred_at);

-- Impide editar o borrar filas de las tablas de solo inserción.
CREATE OR REPLACE FUNCTION public.padmin_solo_insertar()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  RAISE EXCEPTION 'Esta bitácora es de solo inserción: no se permite %.', TG_OP;
END;
$$;

DROP TRIGGER IF EXISTS payment_webhook_events_solo_insertar ON public.payment_webhook_events;
CREATE TRIGGER payment_webhook_events_solo_insertar
BEFORE UPDATE OR DELETE ON public.payment_webhook_events
FOR EACH ROW EXECUTE FUNCTION public.padmin_solo_insertar();

DROP TRIGGER IF EXISTS reservation_events_solo_insertar ON public.reservation_events;
CREATE TRIGGER reservation_events_solo_insertar
BEFORE UPDATE OR DELETE ON public.reservation_events
FOR EACH ROW EXECUTE FUNCTION public.padmin_solo_insertar();

-- Acceso: solo administradores leen. Las escrituras las hace el servidor con service_role.
ALTER TABLE public.reservation_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_webhook_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reservation_events ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.reservation_payments, public.payment_webhook_events,
  public.reservation_events FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.reservation_payments, public.payment_webhook_events,
  public.reservation_events TO authenticated;
GRANT ALL ON public.reservation_payments, public.payment_webhook_events,
  public.reservation_events TO service_role;

DROP POLICY IF EXISTS reservation_payments_admin_read ON public.reservation_payments;
CREATE POLICY reservation_payments_admin_read ON public.reservation_payments
FOR SELECT TO authenticated
USING (public.padmin_is_admin());

DROP POLICY IF EXISTS payment_webhook_events_admin_read ON public.payment_webhook_events;
CREATE POLICY payment_webhook_events_admin_read ON public.payment_webhook_events
FOR SELECT TO authenticated
USING (public.padmin_is_admin());

DROP POLICY IF EXISTS reservation_events_admin_read ON public.reservation_events;
CREATE POLICY reservation_events_admin_read ON public.reservation_events
FOR SELECT TO authenticated
USING (public.padmin_is_admin());
