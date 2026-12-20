-- DukaSmart Database v2. Source migration only; NOT applied to a hosted project.
-- Offline sales are accepted even when stock becomes negative. Server timestamps,
-- append-only ledgers, tenant RLS and security-definer RPCs are enforced here.

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create type public.shop_role as enum ('owner','cashier');
create type public.payment_method as enum ('cash','mobile_money');
create type public.stock_movement_type as enum ('in','out','adjustment','sale','reversal');
create type public.sale_status as enum ('completed','voided');

create table public.shops (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null unique references auth.users(id) on delete restrict,
 name text not null check(length(trim(name)) between 2 and 120),
 currency char(3) not null default 'TZS' check(currency='TZS'),
 timezone text not null default 'Africa/Dar_es_Salaam',
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz
);
create table public.users (
 user_id uuid primary key references auth.users(id) on delete cascade,
 shop_id uuid not null references public.shops(id) on delete restrict,
 role public.shop_role not null, full_name text not null check(length(trim(full_name)) between 2 and 120),
 phone text, is_active boolean not null default true,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 unique(shop_id,user_id)
);
create table public.products (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 name text not null check(length(trim(name)) between 1 and 160), sku text, barcode text,
 buy_price numeric(14,2) not null default 0 check(buy_price>=0),
 sell_price numeric(14,2) not null check(sell_price>=0),
 stock_qty numeric(14,3) not null default 0,
 low_stock_threshold numeric(14,3) not null default 0 check(low_stock_threshold>=0),
 unit text not null default 'pcs', is_active boolean not null default true,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 unique(shop_id,id), unique(shop_id,sku), unique(shop_id,barcode)
);
create table public.customers (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 name text not null check(length(trim(name)) between 1 and 160), phone text, notes text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 unique(shop_id,id)
);
create table public.sales (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 cashier_id uuid not null references auth.users(id) on delete restrict, customer_id uuid, client_id uuid not null,
 status public.sale_status not null default 'completed',
 subtotal numeric(14,2) not null check(subtotal>=0), discount numeric(14,2) not null default 0 check(discount>=0),
 total numeric(14,2) not null check(total>=0), note text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 unique(shop_id,client_id), unique(shop_id,id),
 foreign key(shop_id,customer_id) references public.customers(shop_id,id)
);
create table public.sale_items (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 sale_id uuid not null, product_id uuid not null, product_name text not null,
 quantity numeric(14,3) not null check(quantity>0), unit_price numeric(14,2) not null check(unit_price>=0),
 unit_cost numeric(14,2) not null default 0 check(unit_cost>=0), line_total numeric(14,2) not null check(line_total>=0),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 foreign key(shop_id,sale_id) references public.sales(shop_id,id),
 foreign key(shop_id,product_id) references public.products(shop_id,id)
);
create table public.debts (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 sale_id uuid not null unique, customer_id uuid not null, original_amount numeric(14,2) not null check(original_amount>0),
 due_date date, note text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 unique(shop_id,id),
 foreign key(shop_id,sale_id) references public.sales(shop_id,id),
 foreign key(shop_id,customer_id) references public.customers(shop_id,id)
);
create table public.payments (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 sale_id uuid, debt_id uuid, user_id uuid not null references auth.users(id) on delete restrict,
 method public.payment_method not null, amount numeric(14,2) not null check(amount>0),
 reference text, client_id uuid not null,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 check((sale_id is not null) <> (debt_id is not null)),
 foreign key(shop_id,sale_id) references public.sales(shop_id,id),
 foreign key(shop_id,debt_id) references public.debts(shop_id,id),
 unique(shop_id,client_id)
);
create table public.stock_movements (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 product_id uuid not null, user_id uuid not null references auth.users(id) on delete restrict,
 movement_type public.stock_movement_type not null, quantity_delta numeric(14,3) not null check(quantity_delta<>0),
 reference_id uuid, note text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 foreign key(shop_id,product_id) references public.products(shop_id,id)
);
create table public.expenses (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 user_id uuid not null references auth.users(id) on delete restrict, category text not null,
 amount numeric(14,2) not null check(amount>0), note text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz
);
create table public.sale_voids (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 sale_id uuid not null, owner_id uuid not null references auth.users(id) on delete restrict,
 reason text not null check(length(trim(reason))>=5),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz,
 foreign key(shop_id,sale_id) references public.sales(shop_id,id), unique(sale_id)
);
create table public.audit_logs (
 id uuid primary key default gen_random_uuid(), shop_id uuid not null references public.shops(id) on delete restrict,
 user_id uuid not null references auth.users(id) on delete restrict, action text not null,
 entity_type text not null, entity_id uuid, metadata jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(), deleted_at timestamptz
);

create index products_shop_active_idx on public.products(shop_id,is_active) where deleted_at is null;
create index customers_shop_idx on public.customers(shop_id) where deleted_at is null;
create index sales_shop_created_idx on public.sales(shop_id,created_at desc);
create index sales_cashier_created_idx on public.sales(shop_id,cashier_id,created_at desc);
create index sale_items_sale_idx on public.sale_items(shop_id,sale_id);
create index payments_sale_idx on public.payments(shop_id,sale_id) where sale_id is not null;
create index payments_debt_idx on public.payments(shop_id,debt_id) where debt_id is not null;
create index debts_customer_idx on public.debts(shop_id,customer_id);
create index stock_movements_product_idx on public.stock_movements(shop_id,product_id,created_at desc);
create index expenses_shop_created_idx on public.expenses(shop_id,created_at desc);

create or replace function private.set_server_timestamps()
returns trigger language plpgsql set search_path='' as $$
begin
 if tg_op='INSERT' then new.created_at:=pg_catalog.now(); end if;
 new.updated_at:=pg_catalog.now(); return new;
end; $$;
do $$
declare t text;
begin
 foreach t in array array['shops','users','products','customers','sales','sale_items','debts','payments','stock_movements','expenses','sale_voids','audit_logs'] loop
  execute pg_catalog.format('create trigger %I before insert or update on public.%I for each row execute function private.set_server_timestamps()',t||'_server_timestamps',t);
 end loop;
end; $$;

create or replace function private.current_shop_id()
returns uuid language sql stable security definer set search_path='' as $$
 select u.shop_id from public.users u where u.user_id=(select auth.uid()) and u.is_active and u.deleted_at is null limit 1;
$$;
create or replace function private.current_user_role()
returns public.shop_role language sql stable security definer set search_path='' as $$
 select u.role from public.users u where u.user_id=(select auth.uid()) and u.is_active and u.deleted_at is null limit 1;
$$;
grant execute on function private.current_shop_id() to authenticated;
grant execute on function private.current_user_role() to authenticated;

-- Owner identity is always auth.uid(); client-supplied owner/user ids are not accepted.
create or replace function private.bootstrap_shop(p_shop_name text,p_full_name text)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_shop uuid;
begin
 if v_user is null then raise exception 'Authentication required' using errcode='28000'; end if;
 if length(trim(coalesce(p_shop_name,''))) not between 2 and 120 then raise exception 'Shop name must be 2-120 characters'; end if;
 if length(trim(coalesce(p_full_name,''))) not between 2 and 120 then raise exception 'Owner name must be 2-120 characters'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('dukas:bootstrap:'||v_user::text,0));
 if exists(select 1 from public.users where user_id=v_user and deleted_at is null) then
  select shop_id into v_shop from public.users where user_id=v_user and deleted_at is null; return v_shop;
 end if;
 insert into public.shops(owner_id,name) values(v_user,trim(p_shop_name)) returning id into v_shop;
 insert into public.users(user_id,shop_id,role,full_name,phone)
  select v_user,v_shop,'owner',trim(p_full_name),au.phone from auth.users au where au.id=v_user;
 if not found then raise exception 'Authenticated user record was not found'; end if;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id) values(v_shop,v_user,'shop.created','shop',v_shop);
 return v_shop;
end; $$;
revoke all on function private.bootstrap_shop(text,text) from public,anon;
grant execute on function private.bootstrap_shop(text,text) to authenticated;
create or replace function public.bootstrap_shop(p_shop_name text,p_full_name text)
returns uuid language sql security invoker set search_path='' as $$ select private.bootstrap_shop(p_shop_name,p_full_name); $$;
revoke all on function public.bootstrap_shop(text,text) from public,anon;
grant execute on function public.bootstrap_shop(text,text) to authenticated;

-- Idempotent sale write: lock shop/client request key, then lock products in UUID order.
-- Stock may become negative; no stock-availability rejection blocks an offline sale.
create or replace function private.create_sale(p_client_id uuid,p_items jsonb,p_payments jsonb,p_customer_id uuid default null,p_discount numeric default 0)
returns uuid language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid(); v_shop uuid; v_sale uuid:=gen_random_uuid(); v_existing uuid;
 v_subtotal numeric(14,2):=0; v_total numeric(14,2); v_paid numeric(14,2):=0;
 x jsonb; p public.products%rowtype; q numeric(14,3); line numeric(14,2);
begin
 select shop_id into v_shop from public.users where user_id=v_user and is_active and deleted_at is null;
 if v_user is null or v_shop is null then raise exception 'Active shop membership required' using errcode='42501'; end if;
 if p_client_id is null then raise exception 'client_id required'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_shop::text||':'||p_client_id::text,0));
 select id into v_existing from public.sales where shop_id=v_shop and client_id=p_client_id;
 if v_existing is not null then return v_existing; end if;
 if coalesce(jsonb_typeof(p_items),'')<>'array' or jsonb_array_length(p_items)=0 then raise exception 'At least one item is required'; end if;
 if coalesce(jsonb_typeof(p_payments),'')<>'array' then raise exception 'payments must be an array'; end if;
 if coalesce(p_discount,0)<0 then raise exception 'Discount cannot be negative'; end if;
 if p_customer_id is not null and not exists(select 1 from public.customers where id=p_customer_id and shop_id=v_shop and deleted_at is null) then raise exception 'Customer not found'; end if;
 if exists(select 1 from jsonb_array_elements(p_items) as e(value) group by e.value->>'product_id' having count(*)>1) then raise exception 'Duplicate product lines'; end if;
 perform 1 from public.products pr join (select distinct (e.value->>'product_id')::uuid id from jsonb_array_elements(p_items) as e(value)) ids on ids.id=pr.id
  where pr.shop_id=v_shop and pr.deleted_at is null order by pr.id for update;
 for x in select value from jsonb_array_elements(p_items) loop
  if coalesce(x->>'product_id','')='' or coalesce(x->>'quantity','')='' then raise exception 'Item requires product_id and quantity'; end if;
  q:=(x->>'quantity')::numeric; if q<=0 then raise exception 'Quantity must be positive'; end if;
  select * into p from public.products where id=(x->>'product_id')::uuid and shop_id=v_shop and deleted_at is null and is_active;
  if not found then raise exception 'Product not found or inactive'; end if;
  v_subtotal:=v_subtotal+round(p.sell_price*q,2);
 end loop;
 if coalesce(p_discount,0)>v_subtotal then raise exception 'Discount exceeds subtotal'; end if;
 v_total:=round(v_subtotal-coalesce(p_discount,0),2);
 for x in select value from jsonb_array_elements(p_payments) loop
  if coalesce(x->>'client_id','')='' then raise exception 'Payment client_id required'; end if;
  if (x->>'amount')::numeric<=0 then raise exception 'Payment amount must be positive'; end if;
  if (x->>'method') not in ('cash','mobile_money') then raise exception 'Unsupported payment method'; end if;
  v_paid:=v_paid+(x->>'amount')::numeric;
 end loop;
 if v_paid>v_total then raise exception 'Payments exceed sale total'; end if;
 if v_total>v_paid and p_customer_id is null then raise exception 'Customer required for credit balance'; end if;
 insert into public.sales(id,shop_id,cashier_id,customer_id,client_id,subtotal,discount,total)
  values(v_sale,v_shop,v_user,p_customer_id,p_client_id,v_subtotal,coalesce(p_discount,0),v_total);
 for x in select value from jsonb_array_elements(p_items) loop
  select * into p from public.products where id=(x->>'product_id')::uuid and shop_id=v_shop;
  q:=(x->>'quantity')::numeric; line:=round(p.sell_price*q,2);
  insert into public.sale_items(shop_id,sale_id,product_id,product_name,quantity,unit_price,unit_cost,line_total)
   values(v_shop,v_sale,p.id,p.name,q,p.sell_price,p.buy_price,line);
  update public.products set stock_qty=stock_qty-q where id=p.id and shop_id=v_shop;
  insert into public.stock_movements(shop_id,product_id,user_id,movement_type,quantity_delta,reference_id,note)
   values(v_shop,p.id,v_user,'sale',-q,v_sale,'Sale');
 end loop;
 for x in select value from jsonb_array_elements(p_payments) loop
  insert into public.payments(shop_id,sale_id,user_id,method,amount,reference,client_id)
   values(v_shop,v_sale,v_user,(x->>'method')::public.payment_method,(x->>'amount')::numeric,nullif(x->>'reference',''),(x->>'client_id')::uuid);
 end loop;
 if v_total>v_paid then insert into public.debts(shop_id,sale_id,customer_id,original_amount) values(v_shop,v_sale,p_customer_id,v_total-v_paid); end if;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id) values(v_shop,v_user,'sale.created','sale',v_sale);
 return v_sale;
end; $$;
revoke all on function private.create_sale(uuid,jsonb,jsonb,uuid,numeric) from public,anon;
grant execute on function private.create_sale(uuid,jsonb,jsonb,uuid,numeric) to authenticated;
create or replace function public.create_sale(p_client_id uuid,p_items jsonb,p_payments jsonb,p_customer_id uuid default null,p_discount numeric default 0)
returns uuid language sql security invoker set search_path='' as $$ select private.create_sale(p_client_id,p_items,p_payments,p_customer_id,p_discount); $$;
revoke all on function public.create_sale(uuid,jsonb,jsonb,uuid,numeric) from public,anon;
grant execute on function public.create_sale(uuid,jsonb,jsonb,uuid,numeric) to authenticated;

create or replace function private.void_sale(p_sale_id uuid,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_shop uuid; v_role public.shop_role; r record;
begin
 select shop_id,role into v_shop,v_role from public.users where user_id=v_user and is_active and deleted_at is null;
 if v_user is null or v_role is distinct from 'owner' then raise exception 'Owner permission required' using errcode='42501'; end if;
 if length(trim(coalesce(p_reason,'')))<5 then raise exception 'Void reason must contain at least 5 characters'; end if;
 perform 1 from public.sales where id=p_sale_id and shop_id=v_shop and status='completed' for update;
 if not found then raise exception 'Sale not found or already voided'; end if;
 insert into public.sale_voids(shop_id,sale_id,owner_id,reason) values(v_shop,p_sale_id,v_user,trim(p_reason));
 for r in select product_id,quantity from public.sale_items where shop_id=v_shop and sale_id=p_sale_id loop
  update public.products set stock_qty=stock_qty+r.quantity where id=r.product_id and shop_id=v_shop;
  insert into public.stock_movements(shop_id,product_id,user_id,movement_type,quantity_delta,reference_id,note)
   values(v_shop,r.product_id,v_user,'reversal',r.quantity,p_sale_id,'Sale void reversal');
 end loop;
 update public.sales set status='voided' where id=p_sale_id and shop_id=v_shop;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id,metadata)
  values(v_shop,v_user,'sale.voided','sale',p_sale_id,jsonb_build_object('reason',trim(p_reason)));
end; $$;
revoke all on function private.void_sale(uuid,text) from public,anon;
grant execute on function private.void_sale(uuid,text) to authenticated;
create or replace function public.void_sale(p_sale_id uuid,p_reason text)
returns void language sql security invoker set search_path='' as $$ select private.void_sale(p_sale_id,p_reason); $$;
revoke all on function public.void_sale(uuid,text) from public,anon;
grant execute on function public.void_sale(uuid,text) to authenticated;

create or replace view public.debt_balances with (security_invoker=true) as
select d.id,d.shop_id,d.sale_id,d.customer_id,d.original_amount,
 greatest(0,d.original_amount-coalesce(sum(p.amount) filter(where p.debt_id=d.id),0)) balance,d.due_date,d.created_at
from public.debts d join public.sales s on s.id=d.sale_id and s.shop_id=d.shop_id
left join public.payments p on p.shop_id=d.shop_id and p.debt_id=d.id and p.deleted_at is null
where d.deleted_at is null and s.status='completed'
group by d.id,d.shop_id,d.sale_id,d.customer_id,d.original_amount,d.due_date,d.created_at;

alter table public.shops enable row level security;
alter table public.users enable row level security;
alter table public.products enable row level security;
alter table public.customers enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.debts enable row level security;
alter table public.payments enable row level security;
alter table public.stock_movements enable row level security;
alter table public.expenses enable row level security;
alter table public.sale_voids enable row level security;
alter table public.audit_logs enable row level security;

create policy shops_read_member on public.shops for select to authenticated using(id=private.current_shop_id() and deleted_at is null);
create policy users_read_member on public.users for select to authenticated using(shop_id=private.current_shop_id() and deleted_at is null);
create policy products_read_member on public.products for select to authenticated using(shop_id=private.current_shop_id() and deleted_at is null);
create policy customers_read_member on public.customers for select to authenticated using(shop_id=private.current_shop_id() and deleted_at is null);
create policy sales_read_member on public.sales for select to authenticated using(shop_id=private.current_shop_id());
create policy sale_items_read_member on public.sale_items for select to authenticated using(shop_id=private.current_shop_id());
create policy debts_read_member on public.debts for select to authenticated using(shop_id=private.current_shop_id());
create policy payments_read_member on public.payments for select to authenticated using(shop_id=private.current_shop_id());
create policy stock_read_member on public.stock_movements for select to authenticated using(shop_id=private.current_shop_id());
create policy expenses_read_owner on public.expenses for select to authenticated using(shop_id=private.current_shop_id() and private.current_user_role()='owner');
create policy voids_read_owner on public.sale_voids for select to authenticated using(shop_id=private.current_shop_id() and private.current_user_role()='owner');
create policy audit_read_owner on public.audit_logs for select to authenticated using(shop_id=private.current_shop_id() and private.current_user_role()='owner');

-- Defense-in-depth identity checks. These policies do not grant table INSERT;
-- ledger writes remain RPC-only, but any future grant must still satisfy them.
create policy sales_insert_identity on public.sales for insert to authenticated
 with check(shop_id=private.current_shop_id() and cashier_id=(select auth.uid()));
create policy sale_items_insert_identity on public.sale_items for insert to authenticated
 with check(shop_id=private.current_shop_id() and exists(
  select 1 from public.sales s where s.id=sale_items.sale_id and s.shop_id=sale_items.shop_id and s.cashier_id=(select auth.uid())
 ));
create policy payments_insert_identity on public.payments for insert to authenticated
 with check(shop_id=private.current_shop_id() and user_id=(select auth.uid()));
create policy stock_insert_identity on public.stock_movements for insert to authenticated
 with check(shop_id=private.current_shop_id() and user_id=(select auth.uid()));
create policy expenses_insert_owner_identity on public.expenses for insert to authenticated
 with check(shop_id=private.current_shop_id() and user_id=(select auth.uid()) and private.current_user_role()='owner');
create policy audit_insert_identity on public.audit_logs for insert to authenticated
 with check(shop_id=private.current_shop_id() and user_id=(select auth.uid()));


revoke all on all tables in schema public from anon,authenticated;
grant select on public.shops to authenticated;
grant select(user_id,shop_id,role,full_name,phone,is_active,created_at,updated_at,deleted_at) on public.users to authenticated;
grant select(id,shop_id,name,sku,barcode,sell_price,stock_qty,low_stock_threshold,unit,is_active,created_at,updated_at,deleted_at) on public.products to authenticated;
grant select(id,shop_id,name,phone,notes,created_at,updated_at,deleted_at) on public.customers to authenticated;
grant select on public.sales,public.debts,public.payments,public.stock_movements,public.expenses,public.sale_voids,public.audit_logs to authenticated;
grant select(id,shop_id,sale_id,product_id,product_name,quantity,unit_price,line_total,created_at,updated_at,deleted_at) on public.sale_items to authenticated;
grant select on public.debt_balances to authenticated;

comment on column public.products.buy_price is 'Not granted to authenticated clients; expose only through a role-checked owner RPC.';
comment on column public.sale_items.unit_cost is 'Not granted to authenticated clients; expose only through a role-checked owner RPC.';
comment on table public.payments is 'Split tender: one row per cash/mobile-money portion. Credit is represented by a debt, not a payment method.';
comment on column public.products.stock_qty is 'May be negative so offline sales are accepted; sync reconciles server stock.';


-- Owner-only product maintenance. No direct UPDATE/DELETE table grants are exposed.
create or replace function private.update_product(
 p_product_id uuid,p_name text,p_sku text,p_barcode text,p_buy_price numeric,
 p_sell_price numeric,p_low_stock numeric,p_unit text,p_is_active boolean
) returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_shop uuid;
begin
 select shop_id into v_shop from public.users where user_id=v_user and role='owner' and is_active and deleted_at is null;
 if v_shop is null then raise exception 'Owner permission required' using errcode='42501'; end if;
 if length(trim(coalesce(p_name,''))) not between 1 and 160 or p_buy_price<0 or p_sell_price<0 or p_low_stock<0 or length(trim(coalesce(p_unit,'')))=0 then
  raise exception 'Invalid product values';
 end if;
 update public.products set name=trim(p_name),sku=nullif(trim(coalesce(p_sku,'')),''),barcode=nullif(trim(coalesce(p_barcode,'')),''),
  buy_price=p_buy_price,sell_price=p_sell_price,low_stock_threshold=p_low_stock,unit=trim(p_unit),is_active=p_is_active
  where id=p_product_id and shop_id=v_shop and deleted_at is null;
 if not found then raise exception 'Product not found'; end if;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id)
  values(v_shop,v_user,'product.updated','product',p_product_id);
end; $$;
revoke all on function private.update_product(uuid,text,text,text,numeric,numeric,numeric,text,boolean) from public,anon;
grant execute on function private.update_product(uuid,text,text,text,numeric,numeric,numeric,text,boolean) to authenticated;
create or replace function public.update_product(p_product_id uuid,p_name text,p_sku text,p_barcode text,p_buy_price numeric,p_sell_price numeric,p_low_stock numeric,p_unit text,p_is_active boolean)
returns void language sql security invoker set search_path='' as $$
 select private.update_product(p_product_id,p_name,p_sku,p_barcode,p_buy_price,p_sell_price,p_low_stock,p_unit,p_is_active);
$$;
revoke all on function public.update_product(uuid,text,text,text,numeric,numeric,numeric,text,boolean) from public,anon;
grant execute on function public.update_product(uuid,text,text,text,numeric,numeric,numeric,text,boolean) to authenticated;

create or replace function private.soft_delete_product(p_product_id uuid,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_shop uuid;
begin
 select shop_id into v_shop from public.users where user_id=v_user and role='owner' and is_active and deleted_at is null;
 if v_shop is null then raise exception 'Owner permission required' using errcode='42501'; end if;
 if length(trim(coalesce(p_reason,'')))<3 then raise exception 'Deletion reason required'; end if;
 update public.products set is_active=false,deleted_at=pg_catalog.now()
  where id=p_product_id and shop_id=v_shop and deleted_at is null;
 if not found then raise exception 'Product not found'; end if;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id,metadata)
  values(v_shop,v_user,'product.soft_deleted','product',p_product_id,jsonb_build_object('reason',trim(p_reason)));
end; $$;
revoke all on function private.soft_delete_product(uuid,text) from public,anon;
grant execute on function private.soft_delete_product(uuid,text) to authenticated;
create or replace function public.soft_delete_product(p_product_id uuid,p_reason text)
returns void language sql security invoker set search_path='' as $$ select private.soft_delete_product(p_product_id,p_reason); $$;
revoke all on function public.soft_delete_product(uuid,text) from public,anon;
grant execute on function public.soft_delete_product(uuid,text) to authenticated;

create or replace function private.adjust_stock(p_product_id uuid,p_delta numeric,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_shop uuid;
begin
 select shop_id into v_shop from public.users where user_id=v_user and role='owner' and is_active and deleted_at is null;
 if v_shop is null then raise exception 'Owner permission required' using errcode='42501'; end if;
 if p_delta is null or p_delta=0 or length(trim(coalesce(p_reason,'')))<3 then raise exception 'Non-zero quantity and reason are required'; end if;
 perform 1 from public.products where id=p_product_id and shop_id=v_shop and deleted_at is null for update;
 if not found then raise exception 'Product not found'; end if;
 update public.products set stock_qty=stock_qty+p_delta where id=p_product_id and shop_id=v_shop;
 insert into public.stock_movements(shop_id,product_id,user_id,movement_type,quantity_delta,note)
  values(v_shop,p_product_id,v_user,'adjustment',p_delta,trim(p_reason));
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id,metadata)
  values(v_shop,v_user,'stock.adjusted','product',p_product_id,jsonb_build_object('delta',p_delta,'reason',trim(p_reason)));
end; $$;
revoke all on function private.adjust_stock(uuid,numeric,text) from public,anon;
grant execute on function private.adjust_stock(uuid,numeric,text) to authenticated;
create or replace function public.adjust_stock(p_product_id uuid,p_delta numeric,p_reason text)
returns void language sql security invoker set search_path='' as $$ select private.adjust_stock(p_product_id,p_delta,p_reason); $$;
revoke all on function public.adjust_stock(uuid,numeric,text) from public,anon;
grant execute on function public.adjust_stock(uuid,numeric,text) to authenticated;

create or replace function private.create_expense(p_category text,p_amount numeric,p_note text default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_shop uuid; v_id uuid;
begin
 select shop_id into v_shop from public.users where user_id=v_user and role='owner' and is_active and deleted_at is null;
 if v_shop is null then raise exception 'Owner permission required' using errcode='42501'; end if;
 if length(trim(coalesce(p_category,''))) not between 1 and 80 or p_amount is null or p_amount<=0 then raise exception 'Invalid expense values'; end if;
 insert into public.expenses(shop_id,user_id,category,amount,note)
  values(v_shop,v_user,trim(p_category),p_amount,nullif(trim(coalesce(p_note,'')),'')) returning id into v_id;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id)
  values(v_shop,v_user,'expense.created','expense',v_id);
 return v_id;
end; $$;
revoke all on function private.create_expense(text,numeric,text) from public,anon;
grant execute on function private.create_expense(text,numeric,text) to authenticated;
create or replace function public.create_expense(p_category text,p_amount numeric,p_note text default null)
returns uuid language sql security invoker set search_path='' as $$ select private.create_expense(p_category,p_amount,p_note); $$;
revoke all on function public.create_expense(text,numeric,text) from public,anon;
grant execute on function public.create_expense(text,numeric,text) to authenticated;

-- Debt repayments are distinct from initial sale tender and cannot overpay a debt.
create or replace function private.record_debt_payment(
 p_debt_id uuid,p_client_id uuid,p_method public.payment_method,p_amount numeric,p_reference text default null
) returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_shop uuid; v_original numeric(14,2); v_paid numeric(14,2); v_id uuid;
begin
 select shop_id into v_shop from public.users where user_id=v_user and is_active and deleted_at is null;
 if v_shop is null then raise exception 'Active shop membership required' using errcode='42501'; end if;
 if p_client_id is null or p_amount is null or p_amount<=0 then raise exception 'Payment id and positive amount required'; end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_shop::text||':'||p_client_id::text,0));
 select id into v_id from public.payments where shop_id=v_shop and client_id=p_client_id;
 if v_id is not null then return v_id; end if;
 select d.original_amount into v_original from public.debts d join public.sales s on s.id=d.sale_id and s.shop_id=d.shop_id
  where d.id=p_debt_id and d.shop_id=v_shop and d.deleted_at is null and s.status='completed' for update of d;
 if not found then raise exception 'Debt not found'; end if;
 select coalesce(sum(amount),0) into v_paid from public.payments where shop_id=v_shop and debt_id=p_debt_id and deleted_at is null;
 if p_amount>v_original-v_paid then raise exception 'Payment exceeds outstanding debt'; end if;
 insert into public.payments(shop_id,debt_id,user_id,method,amount,reference,client_id)
  values(v_shop,p_debt_id,v_user,p_method,p_amount,nullif(trim(coalesce(p_reference,'')),''),p_client_id) returning id into v_id;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id,metadata)
  values(v_shop,v_user,'debt.payment_recorded','debt',p_debt_id,jsonb_build_object('amount',p_amount));
 return v_id;
end; $$;
revoke all on function private.record_debt_payment(uuid,uuid,public.payment_method,numeric,text) from public,anon;
grant execute on function private.record_debt_payment(uuid,uuid,public.payment_method,numeric,text) to authenticated;
create or replace function public.record_debt_payment(p_debt_id uuid,p_client_id uuid,p_method public.payment_method,p_amount numeric,p_reference text default null)
returns uuid language sql security invoker set search_path='' as $$
 select private.record_debt_payment(p_debt_id,p_client_id,p_method,p_amount,p_reference);
$$;
revoke all on function public.record_debt_payment(uuid,uuid,public.payment_method,numeric,text) from public,anon;
grant execute on function public.record_debt_payment(uuid,uuid,public.payment_method,numeric,text) to authenticated;

-- Owners can read purchase costs through a narrowly scoped RPC; cashiers cannot.
create or replace function private.owner_product_costs()
returns table(product_id uuid,buy_price numeric)
language sql stable security definer set search_path='' as $$
 select p.id,p.buy_price from public.products p
 where p.shop_id=private.current_shop_id() and p.deleted_at is null and private.current_user_role()='owner';
$$;
revoke all on function private.owner_product_costs() from public,anon;
grant execute on function private.owner_product_costs() to authenticated;
create or replace function public.owner_product_costs()
returns table(product_id uuid,buy_price numeric)
language sql security invoker set search_path='' as $$ select * from private.owner_product_costs(); $$;
revoke all on function public.owner_product_costs() from public,anon;
grant execute on function public.owner_product_costs() to authenticated;

create or replace function private.owner_sale_item_costs()
returns table(sale_item_id uuid,sale_id uuid,unit_cost numeric,quantity numeric,line_cost numeric)
language sql stable security definer set search_path='' as $$
 select i.id,i.sale_id,i.unit_cost,i.quantity,(i.unit_cost*i.quantity)
 from public.sale_items i
 where i.shop_id=private.current_shop_id() and private.current_user_role()='owner';
$$;
revoke all on function private.owner_sale_item_costs() from public,anon;
grant execute on function private.owner_sale_item_costs() to authenticated;
create or replace function public.owner_sale_item_costs()
returns table(sale_item_id uuid,sale_id uuid,unit_cost numeric,quantity numeric,line_cost numeric)
language sql security invoker set search_path='' as $$ select * from private.owner_sale_item_costs(); $$;
revoke all on function public.owner_sale_item_costs() from public,anon;
grant execute on function public.owner_sale_item_costs() to authenticated;
