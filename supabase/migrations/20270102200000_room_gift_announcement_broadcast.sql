create or replace function private.broadcast_wallet_gift_batch()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public, private, realtime, pg_temp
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

revoke all on function private.broadcast_wallet_gift_batch() from public, anon, authenticated;
grant execute on function private.broadcast_wallet_gift_batch() to service_role;

drop trigger if exists wallet_ledger_room_gift_announcement on public.wallet_ledger;
create trigger wallet_ledger_room_gift_announcement
after insert on public.wallet_ledger
referencing new table as new_rows
for each statement
execute function private.broadcast_wallet_gift_batch();
