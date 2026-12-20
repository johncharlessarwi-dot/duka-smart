/** Normalize Tanzanian mobile numbers to E.164. Accepts 06/07 local formats. */
export function normalizeTanzaniaPhone(value: string): string | null {
  const compact = value.trim().replace(/[\s()-]/g, '');
  if (/^\+255[67]\d{8}$/.test(compact)) return compact;
  if (/^255[67]\d{8}$/.test(compact)) return `+${compact}`;
  if (/^0[67]\d{8}$/.test(compact)) return `+255${compact.slice(1)}`;
  return null;
}
