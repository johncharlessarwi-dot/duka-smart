import { describe, expect, it } from 'vitest';
import { normalizeTanzaniaPhone } from './phone';

describe('normalizeTanzaniaPhone', () => {
  it.each([
    ['0712345678', '+255712345678'],
    [' 0712 345 678 ', '+255712345678'],
    ['+255712345678', '+255712345678'],
    ['255712345678', '+255712345678'],
    ['0623456789', '+255623456789'],
  ])('normalizes %s', (input, expected) => {
    expect(normalizeTanzaniaPhone(input)).toBe(expected);
  });

  it.each(['071234567', '0812345678', '+254712345678', 'abc', ''])('rejects %s', input => {
    expect(normalizeTanzaniaPhone(input)).toBeNull();
  });
});
