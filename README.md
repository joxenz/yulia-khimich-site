# YULIA KHIMICH — architecture studio

A bilingual architecture studio website with a private Supabase CMS and a public 360° tour viewer.

## Project files

- `index.html` — public Russian/English homepage.
- `admin.html` — administrator sign-in, tour editor and CMS interface.
- `tour.html` — public Pannellum 360° viewer.
- `config.js` — Supabase URL and browser-safe publishable key. Never put a secret/service-role key here.
- `supabase-setup.sql` — original tour schema reference.
- `cms-setup.sql` — readable copy of the additive CMS migration.
- `supabase/migrations/` — versioned database migrations for future changes.
- `supabase/config.toml` — Supabase CLI project configuration.

## Hosting

The site is a static HTML/CSS/JS project and is published with GitHub Pages:

1. Open repository **Settings → Pages**.
2. Choose **Deploy from a branch**.
3. Select `main` and `/(root)`.
4. Save. The site URL is `https://joxenz.github.io/yulia-khimich-site/`.

## Supabase safety

The configured browser key is a publishable key and is expected to be visible to website visitors. Security must be enforced by Row Level Security (RLS), not by hiding this key.

Never commit or share:
- Supabase secret keys or legacy `service_role` keys;
- database passwords;
- local `.env` files;
- access tokens or recovery links.

The existing `tours` table and `tour-panoramas` bucket are separate from the CMS extension. The CMS migration is additive and does not drop, rename, truncate, or rewrite tour records or tour files.

## Local developer setup

Requirements: Node.js LTS and npm. Docker is needed only if you want to run the local Supabase stack.

```bash
npm install
npx supabase --version
npx supabase login
npx supabase link --project-ref puapjuclhfxdyahzzeru
```

The CLI login and link commands authenticate your local CLI. Do not paste access tokens, database passwords or secret keys into chat.

To run the local Supabase stack (requires Docker):

```bash
npx supabase start
```

To inspect the linked remote schema and generate local migration history, first review the proposed operation. A remote `db pull` changes local migration files and records schema history; do not run it until the project owner has approved that step.

## Database migrations

Migrations are stored in `supabase/migrations/` and are intended to be reviewed and applied in order.

Useful commands:

```bash
npx supabase migration list --remote
npx supabase db diff --remote
npx supabase db push --dry-run --remote
```

**Always inspect `db push --dry-run --remote` before applying a hosted migration.** The dry run is read-only; an actual push changes the remote database.

The current CMS migration creates:
- `site_projects` — bilingual portfolio projects;
- `site_materials` — material/detail cards;
- `site_content` — editable RU/EN text;
- `site_leads` — contact form submissions;
- `site_page_views` — basic page-view records;
- `site-media` — public portfolio image bucket.

It adds RLS policies scoped to the configured administrator email. The migration intentionally leaves `public.tours` and `tour-panoramas` untouched.

## Public intake and rate limiting

The public lead form and page-view counter call the `public-intake` Edge Function. It checks the browser origin and publishable key, validates payloads, uses a hidden honeypot field, and enforces server-side per-IP limits (3 leads per hour and 40 page views per minute). IP addresses are HMAC-hashed with the server-only Supabase secret key before storage; raw IP addresses are not saved. Anonymous roles have no direct INSERT policy on either table. This is a meaningful anti-abuse layer, but it is not a substitute for CAPTCHA; add Turnstile if the site begins receiving automated spam.

The `site-media` bucket is public so published portfolio images can be displayed without a signed-in session. Upload, update and delete operations are restricted to the configured administrator.

## Authentication

The administrator email configured in `admin.html` must match the administrator's Supabase Auth user. In Supabase **Authentication → URL Configuration**, allow:

`https://joxenz.github.io/yulia-khimich-site/admin.html`

Password reset email delivery requires correctly configured SMTP for reliable production delivery.

## Publishing a 360° tour

1. Open `/admin.html` and sign in as the configured administrator.
2. Enter a title and URL slug.
3. Add each room as a separate equirectangular panorama (2:1 JPG, PNG or WebP).
4. Add navigation hotspots between scenes.
5. Save as a draft or publish. Published tours can be viewed without signing in.

## Notes

- The 360° viewer uses Pannellum via jsDelivr.
- The homepage retains its editorial portfolio placeholders until published CMS projects are available.
- Review Supabase Storage limits, Auth settings and backups before the first production migration.
