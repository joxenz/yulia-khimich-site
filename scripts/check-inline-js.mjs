import fs from "node:fs";
import vm from "node:vm";

const htmlFiles = ["index.html", "admin.html", "tour.html"];
let checked = 0;

for (const file of htmlFiles) {
  const source = fs.readFileSync(file, "utf8");
  const scripts = [...source.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script\s*>/gi)];
  for (const match of scripts) {
    if (/\bsrc\s*=/.test(match[1])) continue;
    const code = match[2].trim();
    if (!code) continue;
    new vm.Script(code, { filename: file });
    checked += 1;
  }
}

new vm.Script(fs.readFileSync("config.js", "utf8"), { filename: "config.js" });
checked += 1;

const homepage = fs.readFileSync("index.html", "utf8");
if (!homepage.includes("supabase-js@2.112.3") || !homepage.includes('src="config.js"')) {
  throw new Error("Homepage must load the pinned Supabase client and config.js before its inline CMS code.");
}
if (!homepage.includes('functions.invoke("public-intake"')) {
  throw new Error("Homepage must send public submissions through the Edge Function.");
}
if (homepage.includes('from("site_leads").insert') || homepage.includes('from("site_page_views").insert')) {
  throw new Error("Homepage must not write directly to public intake tables.");
}

const migration = fs.readFileSync("supabase/migrations/20261229000000_create_site_cms.sql", "utf8");
if (/\b(drop\s+table|truncate\s+table|alter\s+table\s+public\.tours)\b/i.test(migration)) {
  throw new Error("CMS migration must not modify the existing tours table.");
}
for (const table of ["site_projects", "site_materials", "site_content", "site_leads", "site_page_views"]) {
  const required = "alter table public." + table + " enable row level security";
  if (!migration.includes(required)) throw new Error("RLS is not enabled for " + table + ".");
}
if (migration.includes('create policy "Public can submit leads"') ||
    migration.includes('create policy "Public records page views"')) {
  throw new Error("Anonymous INSERT policies must stay disabled; use the Edge Function.");
}
if (!migration.includes("grant execute on function public.consume_public_intake_limit") ||
    !migration.includes("grant select, insert, update, delete on private.public_intake_rate_limits to service_role")) {
  throw new Error("The private rate-limit RPC must be restricted to service_role.");
}

const edgeFunction = fs.readFileSync("supabase/functions/public-intake/index.ts", "utf8");
for (const expected of ["HMAC", "consume_public_intake_limit", "p_max_requests: 3", "p_max_requests: 40", "allowedOrigins"]) {
  if (!edgeFunction.includes(expected)) throw new Error("Edge Function is missing required protection: " + expected);
}

console.log("Validated " + checked + " JavaScript blocks, homepage CMS wiring, Edge Function safeguards and migration safety invariants.");
