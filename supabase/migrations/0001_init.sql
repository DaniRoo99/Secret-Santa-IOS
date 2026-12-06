-- Secret Santa: schema iniziale del database Supabase.
-- Da eseguire una sola volta nell'SQL Editor di un progetto nuovo. Include tabelle, funzioni di
-- supporto, trigger, RPC, grant e policy RLS.

-- ============ TABELLE ============
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null default '',
  cognome text not null default '',
  mail text not null default '',
  telefono text not null default '',
  avatar text not null default '',
  created_at timestamptz not null default now()
);

create table public.groups (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  creator_id uuid not null references public.profiles(id),
  politica_ripetizioni text not null default 'forte',
  codice_invito text not null unique
    default upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8)),
  estratto_il timestamptz,
  created_at timestamptz not null default now()
);

create table public.group_members (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table public.exclusions (
  group_id uuid not null,
  giver_id uuid not null,
  receiver_id uuid not null,
  primary key (group_id, giver_id, receiver_id),
  check (giver_id <> receiver_id),
  foreign key (group_id, giver_id)
    references public.group_members(group_id, user_id) on delete cascade,
  foreign key (group_id, receiver_id)
    references public.group_members(group_id, user_id) on delete cascade
);

create table public.draws (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.groups(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table public.assignments (
  draw_id uuid not null references public.draws(id) on delete cascade,
  giver_id uuid not null references public.profiles(id),
  receiver_id uuid not null references public.profiles(id),
  primary key (draw_id, giver_id),
  check (giver_id <> receiver_id)
);

-- ============ FUNZIONI DI SUPPORTO (evitano ricorsione nelle policy) ============
create function public.is_member(g uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.group_members
                 where group_id = g and user_id = (select auth.uid()));
$$;

create function public.is_creator(g uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.groups
                 where id = g and creator_id = (select auth.uid()));
$$;

create function public.shares_group_with(u uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.group_members a
    join public.group_members b on a.group_id = b.group_id
    where a.user_id = (select auth.uid()) and b.user_id = u);
$$;

-- ============ TRIGGER ============
-- Crea il profilo al primo login, usando i metadati del provider (Google li fornisce).
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_full text := coalesce(new.raw_user_meta_data->>'full_name',
                                new.raw_user_meta_data->>'name', '');
begin
  insert into public.profiles (id, nome, cognome, mail, avatar)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'given_name', split_part(v_full, ' ', 1)),
    coalesce(new.raw_user_meta_data->>'family_name',
             nullif(trim(substr(v_full, length(split_part(v_full, ' ', 1)) + 1)), ''), ''),
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'avatar_url', ''));
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Il creatore è automaticamente membro del suo gruppo.
create function public.add_creator_as_member() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.group_members (group_id, user_id) values (new.id, new.creator_id);
  return new;
end $$;

create trigger on_group_created
  after insert on public.groups
  for each row execute function public.add_creator_as_member();

-- ============ RPC ============
create function public.join_group(p_code text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_group uuid;
begin
  select id into v_group from public.groups
   where codice_invito = upper(trim(p_code));
  if v_group is null then raise exception 'invalid_code'; end if;
  insert into public.group_members (group_id, user_id)
  values (v_group, (select auth.uid())) on conflict do nothing;
  return v_group;
end $$;

-- Salva un'estrazione calcolata dal creatore. Verifica che sia una permutazione valida
-- dei membri, senza auto-assegnazioni e senza violare le esclusioni.
create function public.save_draw(p_group uuid, p_pairs jsonb) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v_draw uuid; v_n int; v_tot int; v_g int; v_r int;
begin
  if not public.is_creator(p_group) then raise exception 'not_creator'; end if;
  select count(*) into v_n from public.group_members where group_id = p_group;

  select count(*), count(distinct g), count(distinct r) into v_tot, v_g, v_r
  from (select (e->>'giver')::uuid g, (e->>'receiver')::uuid r
        from jsonb_array_elements(p_pairs) e) p
  where p.g <> p.r
    and exists (select 1 from public.group_members m
                where m.group_id = p_group and m.user_id = p.g)
    and exists (select 1 from public.group_members m
                where m.group_id = p_group and m.user_id = p.r)
    and not exists (select 1 from public.exclusions x
                    where x.group_id = p_group and x.giver_id = p.g and x.receiver_id = p.r);

  if v_n < 3 or jsonb_array_length(p_pairs) <> v_n
     or v_tot <> v_n or v_g <> v_n or v_r <> v_n then
    raise exception 'invalid_draw';
  end if;

  insert into public.draws (group_id) values (p_group) returning id into v_draw;
  insert into public.assignments (draw_id, giver_id, receiver_id)
  select v_draw, (e->>'giver')::uuid, (e->>'receiver')::uuid
  from jsonb_array_elements(p_pairs) e;
  update public.groups set estratto_il = now() where id = p_group;
  return v_draw;
end $$;

revoke execute on all functions in schema public from public, anon;
grant execute on function public.join_group(text), public.save_draw(uuid, jsonb),
  public.is_member(uuid), public.is_creator(uuid), public.shares_group_with(uuid)
  to authenticated;

-- ============ GRANT ============
-- Il ruolo "authenticated" (utenti loggati) può fare solo le operazioni che le policy RLS
-- prevedono. Il ruolo "anon" non ha accesso a nulla. Su group_members, draws e assignments
-- non si scrive dal client: ci pensano join_group, save_draw e i trigger.
grant usage on schema public to authenticated;

grant select, update                 on public.profiles      to authenticated;
grant select, insert, update, delete on public.groups        to authenticated;
grant select, delete                 on public.group_members to authenticated;
grant select, insert, delete         on public.exclusions    to authenticated;
grant select                         on public.draws         to authenticated;
grant select                         on public.assignments   to authenticated;

-- ============ RLS ============
alter table public.profiles      enable row level security;
alter table public.groups        enable row level security;
alter table public.group_members enable row level security;
alter table public.exclusions    enable row level security;
alter table public.draws         enable row level security;
alter table public.assignments   enable row level security;

create policy profiles_select on public.profiles for select to authenticated
  using (id = (select auth.uid()) or public.shares_group_with(id));
create policy profiles_update on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy groups_select on public.groups for select to authenticated
  using (creator_id = (select auth.uid()) or public.is_member(id));
create policy groups_insert on public.groups for insert to authenticated
  with check (creator_id = (select auth.uid()));
create policy groups_update on public.groups for update to authenticated
  using (creator_id = (select auth.uid())) with check (creator_id = (select auth.uid()));
create policy groups_delete on public.groups for delete to authenticated
  using (creator_id = (select auth.uid()));

create policy members_select on public.group_members for select to authenticated
  using (public.is_member(group_id));
create policy members_delete on public.group_members for delete to authenticated
  using (user_id = (select auth.uid()) or public.is_creator(group_id));

-- Esclusioni: le scrive solo chi dona; le legge chi dona e il creatore del gruppo.
create policy excl_select on public.exclusions for select to authenticated
  using (giver_id = (select auth.uid()) or public.is_creator(group_id));
create policy excl_insert on public.exclusions for insert to authenticated
  with check (giver_id = (select auth.uid()));
create policy excl_delete on public.exclusions for delete to authenticated
  using (giver_id = (select auth.uid()));

create policy draws_select on public.draws for select to authenticated
  using (public.is_member(group_id));

-- Abbinamenti: ognuno vede solo il proprio. Nessuna scrittura dal client (solo save_draw).
create policy assign_select on public.assignments for select to authenticated
  using (giver_id = (select auth.uid()));
