-- DevOps CORE v3.0 | Instalação inicial consolidada.
-- Execute uma única vez em um projeto Supabase novo, no SQL Editor.
-- Todas as estruturas são criadas em uma única transação.
begin;
create table public.core_analysts (
 id text primary key, name text not null, color text not null check(color ~ '^#[0-9A-Fa-f]{6}$'),
 avatar text check(avatar is null or (length(avatar)<=160000 and avatar ~ '^data:image/(jpeg|png|webp);base64,[A-Za-z0-9+/=]+$'))
);
insert into public.core_analysts(id,name,color) values ('gilson','Gilson','#047857'),('diego','Diego','#b45309'),('anderson','Anderson','#2563eb'),('matheus','Matheus','#7c3aed');
create table public.core_members (
 user_id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null, can_edit boolean not null default true
);
create table public.core_days (
 day date primary key, analyst_id text references public.core_analysts(id),
 events jsonb not null default '[]'::jsonb check(jsonb_typeof(events)='array' and jsonb_array_length(events)<=20),
 note text not null default '' check(length(note)<=2000),
 shifts jsonb not null default '{}'::jsonb check(jsonb_typeof(shifts)='object'),
 updated_at timestamptz not null default now(), updated_by uuid references auth.users(id) on delete set null
);
create table public.core_lock (
 id integer primary key check(id=1), owner_id uuid, owner_name text, token uuid, expires_at timestamptz
);
insert into public.core_lock(id) values(1);
create table public.core_audit (
 id bigint generated always as identity primary key, at timestamptz not null default now(),
 actor uuid, actor_name text, action text not null, target text not null, before_data jsonb, after_data jsonb
);
-- Reproduce only holidays visible in the source. Carnival follows the team's calendar, not a legal classification.
insert into public.core_days(day,analyst_id,events) values
 ('2027-01-01','diego','[{"type":"feriado","label":"Confraternização Universal","analyst_id":null,"hours":null}]'),
 ('2027-02-02','matheus','[{"type":"feriado","label":"Nossa Senhora dos Navegantes","analyst_id":null,"hours":null}]'),
 ('2027-02-08','diego','[{"type":"feriado","label":"Carnaval","analyst_id":null,"hours":null}]'),
 ('2027-02-09','diego','[{"type":"feriado","label":"Carnaval","analyst_id":null,"hours":null}]');
create function public.core_is_member() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.core_members where user_id=auth.uid());
$$;
create function public.core_can_edit() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.core_members where user_id=auth.uid() and can_edit);
$$;
alter table public.core_analysts enable row level security;
alter table public.core_members enable row level security;
alter table public.core_days enable row level security;
alter table public.core_lock enable row level security;
alter table public.core_audit enable row level security;
revoke all on public.core_analysts,public.core_members,public.core_days,public.core_lock,public.core_audit from anon,authenticated,public;
grant select on public.core_analysts,public.core_members,public.core_days,public.core_audit to authenticated;
create policy analysts_read on public.core_analysts for select to authenticated using((select public.core_is_member()));
create policy members_self on public.core_members for select to authenticated using(user_id=auth.uid());
create policy days_read on public.core_days for select to authenticated using((select public.core_is_member()));
create policy audit_read on public.core_audit for select to authenticated using((select public.core_is_member()));
-- No direct writes or direct lock reads. Token is never returned to other clients.
create function public.core_lock_status() returns jsonb language plpgsql security definer set search_path='' as $$
declare l public.core_lock%rowtype;
begin
 if not public.core_is_member() then raise exception 'Acesso não autorizado'; end if;
 select * into l from public.core_lock where id=1;
 return jsonb_build_object('active',coalesce(l.expires_at>clock_timestamp(),false),'owner_name',case when l.expires_at>clock_timestamp() then l.owner_name end,'expires_at',case when l.expires_at>clock_timestamp() then l.expires_at end);
end; $$;
create function public.core_acquire(p_token uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare l public.core_lock%rowtype; n text;
begin
 if not public.core_can_edit() or p_token is null then raise exception 'Sem permissão de edição'; end if;
 select display_name into n from public.core_members where user_id=auth.uid();
 select * into l from public.core_lock where id=1 for update;
 if l.expires_at>clock_timestamp() and not (l.owner_id=auth.uid() and l.token=p_token) then
  return jsonb_build_object('ok',false,'owner_name',l.owner_name,'expires_at',l.expires_at);
 end if;
 update public.core_lock set owner_id=auth.uid(),owner_name=n,token=p_token,expires_at=clock_timestamp()+interval '2 minutes' where id=1 returning * into l;
 return jsonb_build_object('ok',true,'expires_at',l.expires_at);
end; $$;
create function public.core_renew(p_token uuid) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not public.core_can_edit() then return false; end if;
 update public.core_lock set expires_at=clock_timestamp()+interval '2 minutes' where id=1 and owner_id=auth.uid() and token=p_token and expires_at>clock_timestamp();
 return found;
end; $$;
create function public.core_release(p_token uuid) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not public.core_is_member() then return false; end if;
 update public.core_lock set owner_id=null,owner_name=null,token=null,expires_at=null where id=1 and owner_id=auth.uid() and token=p_token;
 return found;
end; $$;
-- Internal check obtains the same row lock used for acquisition. Transaction ends only after all writes.
create function public.core_assert_lock(p_token uuid) returns void language plpgsql security definer set search_path='' as $$
declare l public.core_lock%rowtype;
begin
 if not public.core_can_edit() then raise exception 'Sem permissão de edição'; end if;
 select * into l from public.core_lock where id=1 for update;
 if l.owner_id is distinct from auth.uid() or l.token is distinct from p_token or p_token is null or l.expires_at is null or l.expires_at<=clock_timestamp() then raise exception 'Bloqueio expirado ou inválido. Reabra a edição.'; end if;
end; $$;
create function public.core_save_days(p_token uuid,p_days jsonb) returns integer language plpgsql security definer set search_path='' as $$
declare item jsonb; ev jsonb; d date; a text; h numeric; old jsonb; newrow jsonb; n text; count_rows integer:=0; shift_key text; shift_val jsonb; shift_data jsonb;
begin
 perform public.core_assert_lock(p_token);
 if p_days is null or jsonb_typeof(p_days)<>'array' or jsonb_array_length(p_days) not between 1 and 366 then raise exception 'Envie de 1 a 366 dias'; end if;
 select display_name into n from public.core_members where user_id=auth.uid();
 for item in select value from jsonb_array_elements(p_days) loop
  d:=(item->>'day')::date; a:=item->>'analyst_id';
  if d is null or d < date '2000-01-01' or d > date '2100-12-31' or jsonb_typeof(item->'events') is distinct from 'array' or jsonb_array_length(item->'events')>20 then raise exception 'Dia ou eventos inválidos'; end if;
  for ev in select value from jsonb_array_elements(item->'events') loop
   if coalesce(ev->>'type','') not in ('feriado','compensacao','compensacao_integral','folga','ferias','atestado','hora_extra','outro') or length(coalesce(ev->>'label',''))>300 then raise exception 'Evento inválido'; end if;
   if ev->>'analyst_id' is not null and not exists(select 1 from public.core_analysts where id=ev->>'analyst_id') then raise exception 'Analista inválido'; end if;
   if ev->>'type'='ferias' and ev->>'analyst_id' is null then raise exception 'Informe o analista em férias'; end if;
   h:=(ev->>'hours')::numeric;
   if h is not null and (h<=0 or h>24) then raise exception 'Horas inválidas'; end if;
   if ev->>'type' in ('compensacao','compensacao_integral','hora_extra') and (h is null or ev->>'analyst_id' is null) then raise exception 'Informe analista e horas'; end if;
  end loop;
  if item ? 'shifts' then
   shift_data:=item->'shifts';
   if jsonb_typeof(shift_data) is distinct from 'object' then raise exception 'Jornadas inválidas'; end if;
   for shift_key,shift_val in select key,value from jsonb_each(shift_data) loop
    if not exists(select 1 from public.core_analysts where id=shift_key) or jsonb_typeof(shift_val) is distinct from 'object' or coalesce(shift_val->>'status','') not in ('trabalho','folga','ferias','compensacao','atestado','feriado','sem_escala') then raise exception 'Jornada ou analista inválido'; end if;
    if shift_val->>'status'='trabalho' then
     if coalesce(shift_val->>'start','') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' then raise exception 'Horário de entrada inválido'; end if;
    elsif shift_val->>'start' is not null then raise exception 'Horário informado para jornada sem trabalho'; end if;
    if (shift_val - 'status' - 'start') <> '{}'::jsonb then raise exception 'Campos de jornada inválidos'; end if;
   end loop;
  else
   select shifts into shift_data from public.core_days where day=d;
   shift_data:=coalesce(shift_data,'{}'::jsonb);
  end if;
  select to_jsonb(t) into old from public.core_days t where day=d;
  insert into public.core_days(day,analyst_id,events,note,shifts,updated_at,updated_by) values(d,a,item->'events',coalesce(item->>'note',''),shift_data,clock_timestamp(),auth.uid())
  on conflict(day) do update set analyst_id=excluded.analyst_id,events=excluded.events,note=excluded.note,shifts=excluded.shifts,updated_at=excluded.updated_at,updated_by=excluded.updated_by;
  select to_jsonb(t) into newrow from public.core_days t where day=d;
  insert into public.core_audit(actor,actor_name,action,target,before_data,after_data) values(auth.uid(),n,'save_day',d::text,old,newrow);
  count_rows:=count_rows+1;
 end loop;
 perform public.core_release(p_token);
 return count_rows;
end; $$;
create function public.core_save_avatar(p_token uuid,p_analyst text,p_avatar text) returns boolean language plpgsql security definer set search_path='' as $$
declare n text; old jsonb; newrow jsonb;
begin
 perform public.core_assert_lock(p_token);
 select display_name into n from public.core_members where user_id=auth.uid();
 select jsonb_build_object('has_avatar',avatar is not null) into old from public.core_analysts where id=p_analyst;
 update public.core_analysts set avatar=p_avatar where id=p_analyst;
 if not found then raise exception 'Analista não encontrado'; end if;
 newrow:=jsonb_build_object('has_avatar',p_avatar is not null);
 insert into public.core_audit(actor,actor_name,action,target,before_data,after_data) values(auth.uid(),n,'save_avatar',p_analyst,old,newrow);
 perform public.core_release(p_token);
 return true;
end; $$;
revoke execute on function public.core_is_member(),public.core_can_edit(),public.core_lock_status(),public.core_acquire(uuid),public.core_renew(uuid),public.core_release(uuid),public.core_assert_lock(uuid),public.core_save_days(uuid,jsonb),public.core_save_avatar(uuid,text,text) from public,anon,authenticated;
grant execute on function public.core_is_member(),public.core_can_edit(),public.core_lock_status(),public.core_acquire(uuid),public.core_renew(uuid),public.core_release(uuid),public.core_save_days(uuid,jsonb),public.core_save_avatar(uuid,text,text) to authenticated;
-- Controle de revisão e leitura consolidada (snapshot).
create table public.core_revision (id integer primary key check(id=1), days_rev bigint not null default 1, people_rev bigint not null default 1);
insert into public.core_revision(id) values(1);
alter table public.core_revision enable row level security;
revoke all on public.core_revision from public,anon,authenticated;
create function public.core_bump_revision() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if TG_TABLE_NAME='core_days' then update public.core_revision set days_rev=days_rev+1 where id=1;
 else update public.core_revision set people_rev=people_rev+1 where id=1; end if;
 return null;
end; $$;
revoke execute on function public.core_bump_revision() from public,anon,authenticated;
create trigger core_days_revision after insert or update or delete or truncate on public.core_days for each statement execute function public.core_bump_revision();
create trigger core_people_revision after insert or update or delete or truncate on public.core_analysts for each statement execute function public.core_bump_revision();
-- STABLE: revision, rows and profiles come from the same transaction snapshot.
create function public.core_snapshot(p_start date,p_end date,p_days_rev text default null,p_people_rev text default null) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare r public.core_revision%rowtype; l public.core_lock%rowtype; result jsonb; active_lock boolean;
begin
 if not public.core_is_member() then raise exception 'Acesso não autorizado'; end if;
 if p_start is null or p_end is null or p_end<p_start or p_end-p_start>41 then raise exception 'Intervalo inválido'; end if;
 select * into r from public.core_revision where id=1;
 select * into l from public.core_lock where id=1;
 active_lock:=coalesce(l.expires_at>statement_timestamp(),false);
 result:=jsonb_build_object('days_rev',r.days_rev::text,'people_rev',r.people_rev::text,'lock',jsonb_build_object('active',active_lock,'owner_name',case when active_lock then l.owner_name end,'expires_at',case when active_lock then l.expires_at end));
 if p_days_rev is distinct from r.days_rev::text then
  result:=result||jsonb_build_object('rows',(select coalesce(jsonb_agg(jsonb_build_object('day',d.day,'analyst_id',d.analyst_id,'events',d.events,'note',d.note,'shifts',d.shifts) order by d.day),'[]'::jsonb) from public.core_days d where d.day between p_start and p_end));
 end if;
 if p_people_rev is distinct from r.people_rev::text then
  result:=result||jsonb_build_object('people',(select coalesce(jsonb_agg(to_jsonb(a) order by a.id),'[]'::jsonb) from public.core_analysts a));
 end if;
 return result;
end; $$;
revoke execute on function public.core_snapshot(date,date,text,text) from public,anon,authenticated;
grant execute on function public.core_snapshot(date,date,text,text) to authenticated;
commit;
