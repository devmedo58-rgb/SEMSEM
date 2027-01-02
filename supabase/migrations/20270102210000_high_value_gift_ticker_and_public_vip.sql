-- Publish the sender's unit gift price in the global room ticker.
create or replace function private.broadcast_wallet_gift_batch()
returns trigger
language plpgsql
set search_path to 'pg_catalog', 'public', 'private', 'realtime', 'pg_temp'
as $function$
declare
  gift_batch record;
begin
  for gift_batch in
    select
      wl.room_id,
      wl.user_id,
      coalesce(nullif(sp.display_name, ''), 'عضو') as sender_name,
      coalesce(nullif(wl.metadata->>'gift_name', ''), 'هدية') as gift_name,
      max(abs(wl.amount))::bigint as gift_price,
      count(*)::integer as gift_count,
      string_agg(
        distinct coalesce(nullif(rp.display_name, ''), 'عضو'),
        '، ' order by coalesce(nullif(rp.display_name, ''), 'عضو')
      ) as recipient_name
    from new_rows as wl
    left join public.profiles as sp on sp.id = wl.user_id
    left join public.profiles as rp
      on rp.id = case
        when coalesce(wl.metadata->>'recipient_id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        then (wl.metadata->>'recipient_id')::uuid
        else null
      end
    where wl.kind = 'gift'
      and wl.room_id is not null
      and coalesce(wl.metadata->>'recipient_id', '') <> ''
    group by wl.room_id, wl.user_id, sp.display_name,
      wl.metadata->>'gift_name', wl.created_at
  loop
    perform realtime.send(
      payload => jsonb_build_object(
        'roomId', gift_batch.room_id,
        'senderName', gift_batch.sender_name,
        'gift', gift_batch.gift_name,
        'giftPrice', gift_batch.gift_price,
        'recipientName', gift_batch.recipient_name,
        'count', gift_batch.gift_count
      ),
      event => 'gift_throw',
      topic => 'global-cannon-announcements',
      private => true
    );
  end loop;
  return null;
end;
$function$;

-- Allow signed-in members to display another member's active VIP level in
-- the mini profile without granting direct access to the VIP account table.
create or replace function private.get_public_vip_level(p_user_id uuid)
returns smallint
language sql
stable
security definer
set search_path to ''
as $function$
  select v.vip_level
  from public.semsema_vip_accounts v
  where auth.uid() is not null
    and v.user_id = p_user_id
    and v.expires_at > now()
  order by v.updated_at desc
  limit 1
$function$;

revoke all on function private.get_public_vip_level(uuid) from public;
revoke all on function private.get_public_vip_level(uuid) from anon;
grant usage on schema private to authenticated;
grant execute on function private.get_public_vip_level(uuid) to authenticated;

create or replace function public.get_member_vip_level(p_user_id uuid)
returns smallint
language sql
stable
security invoker
set search_path to ''
as $function$
  select private.get_public_vip_level(p_user_id)
$function$;

revoke all on function public.get_member_vip_level(uuid) from public;
revoke all on function public.get_member_vip_level(uuid) from anon;
grant execute on function public.get_member_vip_level(uuid) to authenticated;
