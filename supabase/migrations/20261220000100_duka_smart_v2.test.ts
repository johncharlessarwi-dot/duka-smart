import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

const migration = readFileSync(
  new URL('./20261220000100_duka_smart_v2.sql', import.meta.url),
  'utf8',
);

describe('DukaSmart Database v2 migration contract', () => {
  const tables = [
    'shops', 'users', 'products', 'customers', 'sales', 'sale_items',
    'debts', 'payments', 'stock_movements', 'expenses', 'sale_voids', 'audit_logs',
  ];

  it.each(tables)('enables row-level security on %s', (table) => {
    expect(migration).toMatch(new RegExp(
      `alter table public\\.${table} enable row level security;`,
      'i',
    ));
  });

  it('keeps the migration tenant-scoped and enables RLS on every business table', () => {
    expect(tables).toHaveLength(12);
    expect(migration).toContain('private.current_shop_id()');
    expect(migration).toContain('create policy shops_read_member');
  });

  it('does not expose direct client writes to ledger tables', () => {
    expect(migration).toMatch(/revoke all on all tables in schema public from anon,authenticated/i);
    expect(migration).not.toMatch(/grant\\s+(insert|update|delete|all)\\s+on\\s+public\\.(sales|sale_items|payments|stock_movements)\\s+to\\s+authenticated/i);
  });

  it('does not grant sensitive cost columns to ordinary authenticated reads', () => {
    expect(migration).not.toMatch(/grant\\s+select\\s*\\([^)]*buy_price[^)]*\\)\\s+on\\s+public\\.products\\s+to\\s+authenticated/i);
    expect(migration).not.toMatch(/grant\\s+select\\s*\\([^)]*unit_cost[^)]*\\)\\s+on\\s+public\\.sale_items\\s+to\\s+authenticated/i);
    expect(migration).toContain('private.owner_product_costs()');
    expect(migration).toContain('private.owner_sale_item_costs()');
  });

  it('models credit as a debt rather than a payment method', () => {
    expect(migration).toMatch(/create type public\\.payment_method as enum \\('cash','mobile_money'\\)/i);
    expect(migration).toContain('create table public.debts');
    expect(migration).toContain('create or replace function private.record_debt_payment');
  });

  it('includes idempotent sale creation and owner-controlled voiding', () => {
    expect(migration).toContain('create or replace function private.create_sale');
    expect(migration).toContain('pg_advisory_xact_lock');
    expect(migration).toContain('create or replace function private.void_sale');
    expect(migration).toContain("v_role is distinct from 'owner'");
  });

  it('preserves soft-delete timestamps and server-managed update timestamps', () => {
    expect(migration).toContain('deleted_at timestamptz');
    expect(migration).toContain('updated_at');
    expect(migration).toContain('create trigger');
  });

  it('validates sale JSON shapes and identifiers before casts', () => {
    const hardening = readFileSync(
      new URL('./20261220000200_harden_create_sale_validation.sql', import.meta.url),
      'utf8',
    );
    expect(hardening).toContain("jsonb_typeof(p_items) is distinct from 'array'");
    expect(hardening).toContain("jsonb_typeof(p_payments) is distinct from 'array'");
    expect(hardening).toContain('Duplicate payment client ids');
    expect(hardening).toContain('valid product_id');
    expect(hardening).toContain('valid positive quantity');
  });

  it('keeps PIN hashes isolated and adds validated event-time and credit-limit columns', () => {
    const hardening = readFileSync(
      new URL('./20261220000300_occurred_at_credit_and_pin_security.sql', import.meta.url),
      'utf8',
    );
    expect(hardening).toContain('create table public.user_pin_credentials');
    expect(hardening).toContain('revoke all on public.user_pin_credentials from public, anon, authenticated');
    expect(hardening).toContain('add column occurred_at timestamptz not null');
    expect(hardening).toContain('add column credit_limit numeric(14,2)');
    expect(hardening).toContain('private.validate_occurred_at');
    expect(hardening).toContain("interval '90 days'");
    expect(hardening).toContain("interval '10 minutes'");
  });

  it('uses the Tanzania business timezone and TZS as the default currency', () => {
    expect(migration).toContain("default 'Africa/Dar_es_Salaam'");
    expect(migration).toContain("default 'TZS'");
  });
});
