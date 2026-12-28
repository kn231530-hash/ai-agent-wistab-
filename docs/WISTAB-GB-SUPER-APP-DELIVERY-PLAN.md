# WISTAB AI — Gilgit-Baltistan Business Super App

## Product goal
Build one secure, multilingual business platform for Gilgit-Baltistan, starting with shops and bakeries, then extending to hotels, hostels, malls, wholesalers, factories, and service businesses.

## Core experience
- Public business directory with owner-submitted listings and admin verification.
- Secure sign-up, sign-in, password recovery, and business workspaces.
- Each business owns private records; owners can invite staff with role-based permissions.
- English and Roman Urdu interface.
- Responsive web app, installable as a PWA.

## Shop operations (first release)
- Business profile, products, categories, SKU/barcode fields, stock quantities and low-stock thresholds.
- Customers and suppliers with contact details and balances.
- Sales/POS, invoice numbers, sale items, payment method, discounts and returns.
- Purchases, expenses, stock movements and daily/monthly reports.
- CSV export and printable invoices/reports.

## Business-specific modules (later releases)
- Bakery/restaurant: menu, orders, kitchen workflow and ingredients.
- Hotel/hostel: rooms/beds, occupancy, reservations, check-in/out and payments.
- Mall: shops/tenants, rent, leases and shared facilities.
- Factory/industry: raw materials, production batches, work orders, machinery and staff.
- Wholesale: bulk pricing, purchase orders, supplier ledger and distribution.

## Google Sheets design
- One centrally managed Google Sheets workbook can contain a separate worksheet/tab for each business.
- The app server/service account performs authorized sync; users must not receive access to other businesses' tabs.
- The app database remains the source of truth. Sheets sync is an export/reporting integration, not a replacement for authentication or row-level security.
- Google OAuth/service-account credentials and consent must be configured before live sync can be enabled.
- Add sync status, last-synced time, retry handling and per-business export controls.

## AI Business Manager
- Add live AI only after authenticated database queries and tenant permissions are enforced.
- AI may summarize authorized sales, stock, expenses and reports; it must not invent missing figures.
- Keep provider keys server-side; never expose secret keys in browser code.

## Security and data rules
- Supabase Auth for identity and PostgreSQL Row Level Security for tenant isolation.
- Never put service-role keys in Vite/browser environment variables.
- Do not import or publish unverified public business data as confirmed listings.
- Preserve existing user/account data; use additive migrations and backups.
- Verify policies for every table before real customer data is accepted.

## Delivery gates
1. Resolve the Vercel-to-Supabase project mismatch and confirm the intended database project.
2. Add the Supabase client and implement real auth/business registration.
3. Connect products, customers, sales, expenses and stock to the authenticated business workspace.
4. Test tenant isolation using two separate test accounts.
5. Build and verify the preview deployment.
6. Add Google Sheets OAuth/service-account sync.
7. Add live AI Manager and the industry-specific modules.

## Current verified status (2026-12-28)
- The Vercel project is a Vite app and the development branch contains a business dashboard UI.
- The dashboard currently stores business registrations in React/browser state; the form itself says preview-only.
- The branch contains a Supabase migration for a business schema, but it is not the same schema as the existing WISTAB Account Bot tables inspected separately.
- Vercel environment variable `VITE_SUPABASE_URL` points to project ref `lpjztyejziaunlndpjmg`. The inspected WISTAB Account Bot project ref is `lyvjlutznaiqdkgfjsed`. Confirm the intended project before changing environment variables or applying migrations.
- No live Google Sheets integration or live AI Manager is verified yet.
- Do not call the product production-ready until auth, persistence, tenant isolation and deployment tests pass.
