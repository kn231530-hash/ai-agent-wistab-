# WISTAB AI — Gilgit-Baltistan Business Super App

## Product direction
Turn the current Wistab AI agent marketplace into a multi-tenant business platform while retaining the WISTAB AI name and preserving the existing app on `main` until the replacement is reviewed.

## Recommended delivery order
1. **Data and access foundation:** Supabase Auth, PostgreSQL, tenant isolation, business profiles, member roles, business categories, and product catalogue. Apply migrations only to an explicitly selected Supabase project.
2. **Business directory:** public business profiles, category and district filters, owner-submitted listings, admin verification, and public/private field separation.
3. **Daily shop operations:** products, stock movements, customers, invoices/sales, purchases, expenses, and basic reports.
4. **Specialized workspaces:** bakery production, hotel/hostel rooms and reservations, mall tenants/rent, and factory raw materials/production/workers.
5. **WISTAB AI Manager:** Groq-backed assistant in English and Roman Urdu, with server-side tools restricted to the signed-in user's business and role. AI summaries must use actual database records and clearly label estimates.
6. **Google Sheets:** optional owner-authorized import/export or sync, using Google OAuth and explicit scopes. Never store Google passwords or claim sync is active before authorization.
7. **Mobile delivery:** responsive web/PWA first; Android and iOS packaging after core workflows stabilize.

## Initial business categories
General retail, grocery/supermarket, bakery, restaurant/cafe, hotel, hostel, shopping mall, wholesale, pharmacy, clothing, electronics, hardware/building materials, construction, manufacturing/industry, agriculture/livestock, transport/logistics, tourism/travel, real estate, education, healthcare, professional services, and other.

## Core data rules
- Each private record belongs to one business.
- A user sees business data only when they are an active member of that business.
- Roles: owner, admin, manager, staff, accountant, and viewer.
- Public directory visibility is opt-in; only approved public fields are exposed.
- Business owners submit listings; administrators verify them. Seed categories are not real business listings.
- Store money as integer minor units (for PKR, paisa) or a documented decimal strategy; never use floating-point for financial totals.
- Keep audit history for sensitive changes and exports.
- Do not collect third-party passwords, OTPs, or recovery codes.

## Current repository findings
- Repository: `kn231530-hash/ai-agent-wistab-`
- Front end: React + TypeScript + Vite.
- Existing UI is an AI-agent marketplace; its chat preview explicitly returns demo replies rather than live model responses.
- Existing dependencies include Google GenAI, Express, and Vite; Supabase is not currently installed in this repository.
- No live database or Google Sheets connection was confirmed during inspection.

## Environment prerequisites (not committed)
- Supabase project URL and anon key for the client.
- Supabase service-role key only in server-side environment variables; never expose it in browser code.
- Groq API key only in server-side environment variables.
- Google OAuth client credentials and approved scopes for Sheets integration.

## Safety and rollout
- Work on this feature branch; do not overwrite the production branch until preview and owner review.
- Do not pause, delete, or upgrade any Supabase project without explicit approval.
- Do not invent or bulk-publish unverified Gilgit businesses. Use owner submissions and verification.
- Deploy only after a build check and confirmation of the intended Vercel project/domain.
