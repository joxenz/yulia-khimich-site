# YULIA KHIMICH — architecture studio

A bilingual architecture studio landing page and private CMS for publishing 360° equirectangular tours.

## Files
- `index.html` — public RU/EN homepage and published tour list.
- `admin.html` — password-protected Supabase admin.
- `tour.html` — public Pannellum 360° viewer.
- `config.js` — Supabase project URL and browser publishable key.
- `supabase-setup.sql` — original tour database, RLS and Storage policies.
- `cms-setup.sql` — additive CMS migration for projects, materials, editable copy, leads, page views and the `site-media` bucket.

## Deploy with GitHub Pages
1. Open repository **Settings → Pages**.
2. Under Build and deployment choose **Deploy from a branch**.
3. Select `main` and `/(root)`, then Save.
4. The expected site address is `https://joxenz.github.io/yulia-khimich-site/`.

## Supabase configuration
1. Confirm the project URL in Supabase **Settings → API**. If it differs from the URL in `config.js`, update that file.
2. The publishable key in `config.js` is intended for browser use. Never expose a `service_role` or secret key.
3. The SQL setup may already have been applied. Run `supabase-setup.sql` only if the schema and policies have not already been created; inspect existing policies first.
4. In **Authentication → URL Configuration**, add `https://joxenz.github.io/yulia-khimich-site/**` to Redirect URLs. Keep the local Site URL if you use it during development.
5. The admin email configured in `admin.html` must match the administrator Supabase Auth user. Passwords are managed by Supabase Auth and are not stored in this repository.

## Enable the full CMS (one-time setup)\n1. Open Supabase → SQL Editor → New query.\n2. Copy all of `cms-setup.sql` from this repository, paste it into the editor and run it. This migration is additive and does not drop or replace existing tours.\n3. In Authentication → URL Configuration, allow `https://joxenz.github.io/yulia-khimich-site/admin.html` as a redirect URL if you use password recovery.\n4. Open `/admin.html` and sign in as the configured administrator. The CMS includes projects, materials, media uploads, editable RU/EN copy, inquiries, basic page-view counts, password changes and the existing tour editor.\n5. Add and publish projects/materials in the admin panel. The homepage will show published database entries; if none exist, its current editorial demo content remains visible.\n\nThe inquiry form and page-view counter require the CMS migration. Supabase email delivery for password resets requires SMTP configuration for reliable delivery.\n\n## Publishing a tour
1. Open `/admin.html` and sign in with the administrator email and Supabase password.
2. Enter the project title and URL slug.
3. Add each room as a separate equirectangular panorama (2:1 JPG, PNG or WebP).
4. Add navigation hotspots between scenes. Yaw is horizontal and Pitch vertical, in degrees.
5. Save as draft or publish. Published tours appear on the homepage and can be viewed without login.

## Notes
- The viewer uses Pannellum via jsDelivr.
- The homepage currently contains editorial placeholder project blocks; replace them with real project photographs and project details.
- Review Supabase Storage file size limits and authentication settings before production use.
