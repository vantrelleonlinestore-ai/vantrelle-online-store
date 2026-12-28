CREATE OR REPLACE FUNCTION vantrelle_catalog.redeem_gift_card (
  p_code         text,
  p_amount_pence integer,
  p_order_id     uuid    DEFAULT NULL::uuid
)
  RETURNS TABLE (
    gift_card_id    uuid,
    redeemed_pence  integer,
    remaining_pence integer
  )
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog', 'vantrelle_catalog', 'public'
  AS $function$ declare v_card vantrelle_catalog.gift_cards%rowtype; v_hash text; begin if p_code is null or length(trim(p_code)) < 12 or length(trim(p_code)) > 80 then raise exception 'Invalid gift card code' using errcode = '22023'; end if; if p_amount_pence is null or p_amount_pence <= 0 then raise exception 'Invalid redemption amount' using errcode = '22023'; end if; v_hash := encode(public.digest(convert_to(upper(trim(p_code)), 'UTF8'), 'sha256'), 'hex'); select * into v_card from vantrelle_catalog.gift_cards where code_hash = v_hash for update; if not found then raise exception 'Gift card not found' using errcode = 'P0002'; end if; if v_card.status <> 'active' or v_card.paid_at is null or v_card.activated_at is null then raise exception 'Gift card is not active' using errcode = '55000'; end if; if v_card.expires_at is not null and v_card.expires_at <= now() then update vantrelle_catalog.gift_cards set status = 'expired', updated_at = now() where id = v_card.id; raise exception 'Gift card has expired' using errcode = '55000'; end if; if v_card.remaining_value_pence < p_amount_pence then raise exception 'Insufficient gift card balance' using errcode = '22003'; end if; update vantrelle_catalog.gift_cards set remaining_value_pence = remaining_value_pence - p_amount_pence, status = case when remaining_value_pence - p_amount_pence = 0 then 'redeemed' else 'active' end, updated_at = now() where id = v_card.id returning * into v_card; insert into vantrelle_catalog.gift_card_transactions(gift_card_id, order_id, transaction_type, amount_pence, currency, reference, created_by) values (v_card.id, p_order_id, 'redeem', p_amount_pence, 'GBP', 'Checkout gift card redemption', auth.uid()); return query select v_card.id, p_amount_pence, v_card.remaining_value_pence; end; $function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."redeem_gift_card"(text, integer, uuid) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION "vantrelle_catalog"."redeem_gift_card"(text, integer, uuid) TO "service_role";
