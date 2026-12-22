-- Harden sale RPC input validation. This is a follow-up migration so the original
-- Database v2 migration remains immutable and the change is reviewable.
create or replace function private.create_sale(
 p_client_id uuid,p_items jsonb,p_payments jsonb,
 p_customer_id uuid default null,p_discount numeric default 0
) returns uuid
language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid(); v_shop uuid; v_sale uuid:=gen_random_uuid(); v_existing uuid;
 v_subtotal numeric(14,2):=0; v_total numeric(14,2); v_paid numeric(14,2):=0;
 x jsonb; p public.products%rowtype; q numeric(14,3); line numeric(14,2);
begin
 select shop_id into v_shop from public.users
 where user_id=v_user and is_active and deleted_at is null;
 if v_user is null or v_shop is null then
  raise exception 'Active shop membership required' using errcode='42501';
 end if;
 if p_client_id is null then raise exception 'client_id required'; end if;

 perform pg_catalog.pg_advisory_xact_lock(
  pg_catalog.hashtextextended(v_shop::text||':'||p_client_id::text,0)
 );
 select id into v_existing from public.sales
 where shop_id=v_shop and client_id=p_client_id;
 if v_existing is not null then return v_existing; end if;

 -- Validate JSON container types in separate statements before calling array functions.
 if jsonb_typeof(p_items) is distinct from 'array' then
  raise exception 'items must be an array';
 end if;
 if jsonb_array_length(p_items)=0 then raise exception 'At least one item is required'; end if;
 if jsonb_typeof(p_payments) is distinct from 'array' then
  raise exception 'payments must be an array';
 end if;
 if coalesce(p_discount,0)<0 then raise exception 'Discount cannot be negative'; end if;

 if p_customer_id is not null and not exists(
  select 1 from public.customers
  where id=p_customer_id and shop_id=v_shop and deleted_at is null
 ) then raise exception 'Customer not found'; end if;

 -- Reject malformed identifiers and numeric values before casts or row locks.
 for x in select value from jsonb_array_elements(p_items) loop
  if coalesce(x->>'product_id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
   raise exception 'Each item requires a valid product_id';
  end if;
  if coalesce(x->>'quantity','') !~ '^[0-9]+([.][0-9]{1,3})?$' then
   raise exception 'Each item requires a valid positive quantity';
  end if;
  q:=(x->>'quantity')::numeric;
  if q<=0 then raise exception 'Quantity must be positive'; end if;
 end loop;
 if exists(
  select 1 from jsonb_array_elements(p_items) as e(value)
  group by (e.value->>'product_id')::uuid having count(*)>1
 ) then raise exception 'Duplicate product lines'; end if;

 perform 1
 from public.products pr
 join (
  select distinct (e.value->>'product_id')::uuid id
  from jsonb_array_elements(p_items) as e(value)
 ) ids on ids.id=pr.id
 where pr.shop_id=v_shop and pr.deleted_at is null
 order by pr.id for update;

 for x in select value from jsonb_array_elements(p_items) loop
  q:=(x->>'quantity')::numeric;
  select * into p from public.products
  where id=(x->>'product_id')::uuid and shop_id=v_shop
   and deleted_at is null and is_active;
  if not found then raise exception 'Product not found or inactive'; end if;
  v_subtotal:=v_subtotal+round(p.sell_price*q,2);
 end loop;
 if coalesce(p_discount,0)>v_subtotal then raise exception 'Discount exceeds subtotal'; end if;
 v_total:=round(v_subtotal-coalesce(p_discount,0),2);

 if exists(
  select 1 from jsonb_array_elements(p_payments) as e(value)
  where coalesce(e.value->>'client_id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
     or coalesce(e.value->>'amount','') !~ '^[0-9]+([.][0-9]{1,2})?$'
     or coalesce(e.value->>'method','') not in ('cash','mobile_money')
 ) then raise exception 'Each payment requires a valid id, positive amount and supported method'; end if;
 if exists(
  select 1 from jsonb_array_elements(p_payments) as e(value)
  group by e.value->>'client_id' having count(*)>1
 ) then raise exception 'Duplicate payment client ids'; end if;

 for x in select value from jsonb_array_elements(p_payments) loop
  if (x->>'amount')::numeric<=0 then raise exception 'Payment amount must be positive'; end if;
  v_paid:=v_paid+(x->>'amount')::numeric;
 end loop;
 if v_paid>v_total then raise exception 'Payments exceed sale total'; end if;
 if v_total>v_paid and p_customer_id is null then
  raise exception 'Customer required for credit balance';
 end if;
 if v_total>v_paid and exists(
  select 1 from public.customers c
  where c.id=p_customer_id and c.shop_id=v_shop
    and c.credit_limit is not null
    and (select coalesce(sum(d.original_amount - coalesce((
      select sum(dp.amount) from public.payments dp
      where dp.shop_id=d.shop_id and dp.debt_id=d.id and dp.deleted_at is null
    ),0)),0) from public.debts d
      where d.shop_id=v_shop and d.customer_id=p_customer_id and d.deleted_at is null)
      + (v_total-v_paid) > c.credit_limit
 ) then
  raise exception 'Customer credit limit exceeded';
 end if;

 insert into public.sales(id,shop_id,cashier_id,customer_id,client_id,subtotal,discount,total)
 values(v_sale,v_shop,v_user,p_customer_id,p_client_id,v_subtotal,coalesce(p_discount,0),v_total);

 for x in select value from jsonb_array_elements(p_items) loop
  select * into p from public.products
  where id=(x->>'product_id')::uuid and shop_id=v_shop;
  q:=(x->>'quantity')::numeric;
  line:=round(p.sell_price*q,2);
  insert into public.sale_items(
   shop_id,sale_id,product_id,product_name,quantity,unit_price,unit_cost,line_total
  ) values(v_shop,v_sale,p.id,p.name,q,p.sell_price,p.buy_price,line);
  update public.products set stock_qty=stock_qty-q
  where id=p.id and shop_id=v_shop;
  insert into public.stock_movements(
   shop_id,product_id,user_id,movement_type,quantity_delta,reference_id,note
  ) values(v_shop,p.id,v_user,'sale',-q,v_sale,'Sale');
 end loop;

 for x in select value from jsonb_array_elements(p_payments) loop
  insert into public.payments(shop_id,sale_id,user_id,method,amount,reference,client_id)
  values(
   v_shop,v_sale,v_user,(x->>'method')::public.payment_method,
   (x->>'amount')::numeric,nullif(x->>'reference',''),(x->>'client_id')::uuid
  );
 end loop;
 if v_total>v_paid then
  insert into public.debts(shop_id,sale_id,customer_id,original_amount)
  values(v_shop,v_sale,p_customer_id,v_total-v_paid);
 end if;
 insert into public.audit_logs(shop_id,user_id,action,entity_type,entity_id)
 values(v_shop,v_user,'sale.created','sale',v_sale);
 return v_sale;
end;
$$;

revoke all on function private.create_sale(uuid,jsonb,jsonb,uuid,numeric) from public,anon;
grant execute on function private.create_sale(uuid,jsonb,jsonb,uuid,numeric) to authenticated;
