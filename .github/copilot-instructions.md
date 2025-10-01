# jared-database Development Guidelines

Auto-generated from all feature plans. Last updated: 2025-10-02

## Active Technologies
- TypeScript 5.x (strict) on Next.js 14 App Router + React 18, Next.js server actions, Inngest 3.x, Supabase JS client, TanStack Query, Tailwind CSS + shadcn/ui, pgcrypto, OAuth 2.0 client credentials (001-we-re-building)

## Project Structure
```
backend/
frontend/
tests/
```

## Commands
npm test; npm run lint

## Code Style
TypeScript 5.x (strict) on Next.js 14 App Router: Follow standard conventions

## Recent Changes
- 001-we-re-building: Added TypeScript 5.x (strict) on Next.js 14 App Router + React 18, Next.js server actions, Inngest 3.x, Supabase JS client, TanStack Query, Tailwind CSS + shadcn/ui, pgcrypto, OAuth 2.0 client credentials

## Constitution Reminders
- Arive remains the canonical data source; document any Supabase writes as projections only.
- Logging, transformer tests, and audit trails are mandatory for every feature.
- Inngest automation, retries, and monitoring dashboards must stay in sync with shipped functionality.
- Sensitive data requires encryption and RLS-safe access patterns.
- Maintain sub-1s experiences, TypeScript strictness, and focus scope on validated user needs.
- Update runbooks, plan/spec/task docs, and monitoring when behavior changes.

<!-- MANUAL ADDITIONS START -->
<!-- MANUAL ADDITIONS END -->