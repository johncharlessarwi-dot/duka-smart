-- Stage A hardening: untrusted client event time, credit limits and isolated PIN hashes.
-- Client event times are retained for business reporting; created_at remains server time.

alter table public.sales
  add column occurred_at timestamptz not null default pg_catalog.now();
alter table public.payments
  add column occurred_at timestamptz not null default pg_catalog.now();
alter table public.expenses
  add column occurred_at timestamptz not null default pg_catalog.now();
alter table public.stock_movements
  add column occurred_at timestamptz not null default pg_catalog.now();

alter table public.customers
  add column credit_limit numeric(14,2) null
  check (credit_limit is null or credit_limit >= 0);

create index sales_shop_occurred_idx on public.sales(shop_id, occurred_at desc);
create index payments_shop_occurred_idx on public.payments(shop_id, occurred_at desc);
create index expenses_shop_occurred_idx on public.expenses(shop_id, occurred_at desc);
create index stock_movements_shop_occurred_idx on public.stock_movements(shop_id, occurred_at desc);

-- PIN hashes are isolated from the general user profile and have no client SELECT grant.
create table public.user_pin_credentials (
  user_id uuid primary key,
  shop_id uuid not null references public.shops(id) on delete restrict,
  pin_hash text not null check (length(pin_hash) between 20 and 512),
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  foreign key (shop_id,user_id) references public.users(shop_id,user_id) on delete cascade
);
alter table public.user_pin_credentials enable row level security;
revoke all on public.user_pin_credentials from public, anon, authenticated;

-- Keep event time within a bounded window to limit accidental clock corruption.
-- It remains untrusted: never use it for authorization, ordering of writes or audit chronology.
create or replace function private.validate_occurred_at(p_value timestamptz)
returns timestamptz
language plpgsql immutable set search_path='' as $$
begin
  if p_value is null then return pg_catalog.now(); end if;
  if p_value < pg_catalog.now() - interval '90 days'
     or p_value > pg_catalog.now() + interval '10 minutes' then
    raise exception 'occurred_at is outside the accepted clock window';
  end if;
  return p_value;
end;
$$;
revoke all on function private.validate_occurred_at(timestamptz) from public, anon;
grant execute on function private.validate_occurred_at(timestamptz) to authenticated;

create or replace function private.guard_occurred_at()
returns trigger language plpgsql set search_path='' as $$
begin
  new.occurred_at := private.validate_occurred_at(new.occurred_at);
  return new;
end;
$$;
create trigger sales_guard_occurred_at before insert or update of occurred_at on public.sales
  for each row execute function private.guard_occurred_at();
create trigger payments_guard_occurred_at before insert or update of occurred_at on public.payments
  for each row execute function private.guard_occurred_at();
create trigger expenses_guard_occurred_at before insert or update of occurred_at on public.expenses
  for each row execute function private.guard_occurred_at();
create trigger stock_movements_guard_occurred_at before insert or update of occurred_at on public.stock_movements
  for each row execute function private.guard_occurred_at();

comment on column public.sales.occurred_at is 'Untrusted validated client event time; created_at is authoritative server insertion time.';
comment on column public.payments.occurred_at is 'Untrusted validated client event time; created_at is authoritative server insertion time.';
comment on column public.expenses.occurred_at is 'Untrusted validated client event time; created_at is authoritative server insertion time.';
comment on column public.stock_movements.occurred_at is 'Untrusted validated client event time; created_at is authoritative server insertion time.';
comment on column public.customers.credit_limit is 'Optional maximum outstanding credit; NULL means no configured limit.';
