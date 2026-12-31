<img align="right" width="120" height="120" alt="John Charles Sarwi" style="border-radius: 50%; object-fit: cover;" src="https://avatars.githubusercontent.com/u/263143496?v=4" />

# DukaSmart

Offline-first point-of-sale and shop management PWA for small businesses in Tanzania.

## Current milestone: Stage A — Authentication foundation

- Supabase phone OTP sign-in and verification.
- Tanzania phone normalization (`07…` / `06…` to `+255…`).
- Owner onboarding through the identity-bound `bootstrap_shop` RPC.
- No service-role key or secret in browser code.

## Requirements and local setup

- Node.js 20.9+
- A dedicated Supabase project for DukaSmart

```bash
cp .env.example .env.local
npm install
npm run dev
```

Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` in `.env.local`.

Configure Supabase Authentication → Providers → Phone. For development, configure test phone numbers and their fixed test OTPs in Supabase Auth. Do not hard-code OTPs in this app. For production, connect an SMS provider in Supabase Auth; the client continues to use the same OTP API.

## Database migration

Review `supabase/migrations/20261220000100_duka_smart_v2.sql` before applying it to a **new, dedicated DukaSmart project**. Do not point it at unrelated existing Supabase projects. This migration is source-only and has not been run against a hosted database.

## Offline authentication policy

A cashier must first complete an online OTP login on an enrolled device. Offline unlock will be added later with owner-authorized device enrollment and a local PIN. OTP is not an offline login mechanism. The later PIN implementation must use a salted password KDF, encrypted local data, throttling/lockout and a short offline authorization expiry; no plaintext PIN is stored. Membership/device revocation is checked at the next successful sync.

## Scope boundary

Stage A implements phone OTP, owner shop bootstrap and an authenticated landing route only. Products, POS, debts, reports, offline outbox and production deployment are not part of this stage.

---

## 🎉 Welcome 2027

<p align="center">
  <img src="https://cdn.pixabay.com/animation/2026/12/04/01/50/01-50-50-768_512.gif" alt="Animated Happy New Year 2027 celebration" width="280" />
</p>

<p align="center"><sub>2027 New Year animation by <a href="https://pixabay.com/gifs/new-year-happy-new-year-festivity-29499/">MissKaLem on Pixabay</a> · Pixabay Content License</sub></p>
