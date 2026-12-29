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

const migration = fs.readFileSync("supabase/migrations/20261229000000_create_site_cms.sql", "utf8");
if (/\b(drop\s+table|truncate\s+table|alter\s+table\s+public\.tours)\b/i.test(migration)) {
  throw new Error("CMS migration must not modify the existing tours table.");
}
for (const table of ["site_projects", "site_materials", "site_content", "site_leads", "site_page_views"]) {
  const required = "alter table public." + table + " enable row level security";
  if (!migration.includes(required)) {
    throw new Error("RLS is not enabled for " + table + ".");
  }
}

console.log("Validated " + checked + " JavaScript blocks and CMS migration safety invariants.");
