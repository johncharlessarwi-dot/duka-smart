begin;

select plan(12);

select has_table('public', 'shops', 'shops table exists');
select has_table('public', 'sales', 'sales table exists');
select has_table('public', 'user_pin_credentials', 'isolated PIN credentials table exists');
select ok((select relrowsecurity from pg_class where oid='public.user_pin_credentials'::regclass), 'PIN table has RLS enabled');
select ok(not exists (
  select 1 from pg_policies where schemaname='public' and tablename='user_pin_credentials'
), 'PIN table has no permissive policies');
select ok(not has_table_privilege('anon','public.user_pin_credentials','SELECT'), 'anon cannot select PIN credentials');
select ok(not has_table_privilege('authenticated','public.user_pin_credentials','SELECT'), 'authenticated cannot select PIN credentials');
select ok(not has_table_privilege('authenticated','public.user_pin_credentials','INSERT'), 'authenticated cannot insert PIN credentials');
select ok(not has_table_privilege('authenticated','public.user_pin_credentials','UPDATE'), 'authenticated cannot update PIN credentials');
select ok(not has_table_privilege('authenticated','public.user_pin_credentials','DELETE'), 'authenticated cannot delete PIN credentials');
select ok(not has_column_privilege('authenticated','public.products','buy_price','SELECT'), 'authenticated cannot read buy_price');
select ok(not has_column_privilege('authenticated','public.sale_items','unit_cost','SELECT'), 'authenticated cannot read sale_items.unit_cost');

select * from finish();
rollback;
