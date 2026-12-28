CREATE OR REPLACE FUNCTION vantrelle_catalog.award_order_rewards_after_payment()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'pg_catalog'
  AS $function$
declare
  v_user_id uuid;
  v_eligible_pence bigint;
  v_points bigint;
  v_earned_points bigint;
  v_transaction_id uuid;
  v_was_succeeded boolean := false;
  v_was_refunded boolean := false;
begin
  if tg_op = 'UPDATE' then
    v_was_succeeded := old.status = 'succeeded';
    v_was_refunded := old.status = 'refunded';
  end if;

  -- Only trust payment confirmations written with the Supabase service-role JWT.
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    return new;
  end if;

  if new.status = 'succeeded' and not v_was_succeeded then
    select o.user_id,
           greatest(o.subtotal_pence - o.discount_pence, 0)::bigint
      into v_user_id, v_eligible_pence
    from vantrelle_catalog.orders as o
    where o.id = new.order_id
      and o.status not in ('cancelled', 'refunded')
      and o.currency = 'GBP'
      and new.currency = 'GBP'
      and new.amount_pence = o.total_pence;

    if v_user_id is not null and v_eligible_pence > 0 then
      v_points := floor(v_eligible_pence::numeric / 100)::bigint;

      if v_points > 0 then
        v_transaction_id := null;

        insert into vantrelle_catalog.reward_transactions
          (user_id, reward_type, amount, reason, reference_type, reference_id)
        values
          (v_user_id, 'points', v_points, 'purchase_earned', 'order', new.order_id)
        on conflict do nothing
        returning id into v_transaction_id;

        if v_transaction_id is not null then
          insert into vantrelle_catalog.reward_accounts
            (user_id, points_balance, updated_at)
          values
            (v_user_id, v_points, pg_catalog.now())
          on conflict (user_id) do update
            set points_balance = vantrelle_catalog.reward_accounts.points_balance + excluded.points_balance,
                updated_at = pg_catalog.now();
        end if;
      end if;
    end if;
  end if;

  if new.status = 'refunded' and not v_was_refunded then
    -- Do not reverse points if another successful payment still covers this order.
    if not exists (
      select 1
      from vantrelle_catalog.payment_records as p
      where p.order_id = new.order_id
        and p.id <> new.id
        and p.status = 'succeeded'
    ) then
      select rt.user_id, rt.amount
        into v_user_id, v_earned_points
      from vantrelle_catalog.reward_transactions as rt
      where rt.reference_type = 'order'
        and rt.reference_id = new.order_id
        and rt.reward_type = 'points'
        and rt.reason = 'purchase_earned'
      limit 1;

      if v_user_id is not null and v_earned_points > 0 then
        v_transaction_id := null;

        insert into vantrelle_catalog.reward_transactions
          (user_id, reward_type, amount, reason, reference_type, reference_id)
        values
          (v_user_id, 'points', -v_earned_points, 'purchase_refunded', 'order', new.order_id)
        on conflict do nothing
        returning id into v_transaction_id;

        if v_transaction_id is not null then
          update vantrelle_catalog.reward_accounts
          set points_balance = greatest(points_balance - v_earned_points, 0),
              updated_at = pg_catalog.now()
          where user_id = v_user_id;
        end if;
      end if;
    end if;
  end if;

  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."award_order_rewards_after_payment"() FROM PUBLIC;
