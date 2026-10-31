# Valley Vibes™

Consent-first social discovery for adults in California's Central Valley.

This repository now contains the first implementation slice: a Next.js App Router shell, Supabase SSR/auth plumbing, protected dashboard routing, and the initial Supabase schema for profiles, preferences, blocks, matches, conversations, messages, Moment Right invitations, reports, and safety events.

## Local setup

1. Copy `.env.example` to `.env.local` and provide a Supabase project URL and anonymous key.
2. Install dependencies with `npm install`.
3. Apply `supabase/migrations/20261030200000_initial_valley_vibes.sql` in a development Supabase project only.
4. Run `npm run dev` and open `http://localhost:3000`.

The migration is intentionally not applied to a live database by this change. Review it first, then run it against a separate development project. Never put service-role keys in the browser or commit environment files.

## Product boundaries in this slice

- Profiles are hidden by default and require age verification plus consent confirmation before discovery.
- Exact location is not modeled; only a broad area is available.
- Row Level Security restricts profile editing, preferences, blocks, messages, reports, and Moment Right responses to the relevant authenticated user or conversation members.
- The Moment Right data model uses one pending invite per conversation and a 90-second expiry timestamp. Server-side state-transition enforcement will be added with the invite service.
- Reports are private to the reporter by default. Moderation access will be added through a server-verified role and audit trail.

## Next implementation milestones

1. Build age/consent/profile onboarding and server-validated discovery queries.
2. Add mutual match creation and conversation membership transactions.
3. Implement the Moment Right state machine with atomic expiry and replay protection.
4. Add block/report UI, moderation roles, abuse throttles, account export, and deletion.
5. Add unit, integration, and end-to-end tests before any production launch.
