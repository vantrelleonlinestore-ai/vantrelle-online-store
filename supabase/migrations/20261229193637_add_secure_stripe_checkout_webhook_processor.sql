
create or replace function public.process_stripe_checkout_completed(
  p_event_id text,
  p_event_type text,
  p_payload_sha256 text,
  p_session_id text,
  p_order_id uuid,
  p_payment_record_id uuid,
  p_amount_total integer,
  p_currency text,
  p_payment_status text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_event vantrelle_catalog.stripe_webhook_events%rowtype;
  v_payment vantrelle_catalog.payment_records%rowtype;
  v_order vantrelle_catalog.orders%rowtype;
  v_result jsonb;
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'Only the trusted Stripe webhook can process payment events.';
  end if;

  if p_event_id is null or p_event_id = ''
     or p_event_type <> 'checkout.session.completed'
     or p_session_id is null or p_session_id = ''
     or p_order_id is null or p_payment_record_id is null
     or p_amount_total is null or p_amount_total < 0
     or lower(coalesce(p_currency, '')) <> 'gbp'
     or p_payment_status <> 'paid' then
    raise exception 'Invalid or unsupported Stripe checkout event.';
  end if;

  insert into vantrelle_catalog.stripe_webhook_events
    (event_id, event_type, payload_sha256, processing_status)
  values
    (p_event_id, p_event_type, p_payload_sha256, 'received')
  on conflict (event_id) do nothing;

  select * into v_event
  from vantrelle_catalog.stripe_webhook_events
  where event_id = p_event_id
  for update;

  if v_event.processing_status = 'processed' then
    return jsonb_build_object('status', 'duplicate', 'event_id', p_event_id);
  end if;

  if v_event.event_type <> p_event_type then
    raise exception 'Stripe event ID was previously recorded with a different event type.';
  end if;

  update vantrelle_catalog.stripe_webhook_events
  set processing_status = 'processing', last_error = null
  where event_id = p_event_id;

  select * into v_payment
  from vantrelle_catalog.payment_records
  where id = p_payment_record_id
    and order_id = p_order_id
  for update;

  if not found then
    raise exception 'Matching payment record was not found.';
  end if;

  select * into v_order
  from vantrelle_catalog.orders
  where id = p_order_id
  for update;

  if not found then
    raise exception 'Matching order was not found.';
  end if;

  if v_payment.provider <> 'stripe'
     or v_payment.provider_reference is distinct from p_session_id
     or v_payment.amount_pence <> p_amount_total
     or lower(v_payment.currency) <> 'gbp'
     or lower(v_order.currency) <> 'gbp'
     or coalesce(v_order.card_due_pence, v_order.total_pence) <> p_amount_total then
    raise exception 'Stripe session, payment record, currency or amount does not match the order.';
  end if;

  if v_payment.status not in ('pending', 'succeeded') then
    raise exception 'The matching payment is no longer pending.';
  end if;

  if v_order.status not in ('pending', 'paid') then
    raise exception 'The matching order is not eligible for payment completion.';
  end if;

  v_result := vantrelle_catalog.complete_checkout_payment(p_order_id, true);

  update vantrelle_catalog.stripe_webhook_events
  set processing_status = 'processed',
      processed_at = now(),
      last_error = null
  where event_id = p_event_id;

  return jsonb_build_object('status', 'processed', 'event_id', p_event_id, 'result', v_result);
end;
$function$;

revoke all on function public.process_stripe_checkout_completed(text,text,text,text,uuid,uuid,integer,text,text) from public, anon, authenticated;
grant execute on function public.process_stripe_checkout_completed(text,text,text,text,uuid,uuid,integer,text,text) to service_role;
