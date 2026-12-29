const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const secretKeys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}");
const publishableKeys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}");
const SERVICE_KEY = secretKeys.default ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const PUBLISHABLE_KEY = publishableKeys.default ?? Deno.env.get("SUPABASE_ANON_KEY") ?? "";

const allowedOrigins = new Set([
  "https://joxenz.github.io",
  "http://localhost:5500",
  "http://127.0.0.1:5500",
]);

const encoder = new TextEncoder();

function headers(origin: string) {
  return {
    "Content-Type": "application/json; charset=utf-8",
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-supabase-api-version, traceparent, tracestate, baggage",
    "Vary": "Origin",
  };
}

function json(body: Record<string, unknown>, status: number, origin: string, extra: Record<string, string> = {}) {
  return new Response(JSON.stringify(body), { status, headers: { ...headers(origin), ...extra } });
}

async function postgrest(path: string, payload: Record<string, unknown>, prefer?: string) {
  const response = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    method: "POST",
    headers: {
      "apikey": SERVICE_KEY,
      "Content-Type": "application/json",
      ...(prefer ? { "Prefer": prefer } : {}),
    },
    body: JSON.stringify(payload),
  });
  const responseText = await response.text();
  return {
    ok: response.ok,
    data: responseText ? (() => { try { return JSON.parse(responseText); } catch { return responseText; } })() : null,
    error: response.ok ? null : responseText.slice(0, 500),
  };
}

async function hashIp(ip: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(SERVICE_KEY),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("HMAC", key, encoder.encode(ip));
  return Array.from(new Uint8Array(signature)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

function clientIp(req: Request): string {
  return (req.headers.get("cf-connecting-ip") || req.headers.get("x-forwarded-for")?.split(",")[0] || "").trim();
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin") ?? "";
  if (!origin || !allowedOrigins.has(origin)) return new Response("Forbidden origin", { status: 403 });

  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: headers(origin) });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405, origin);
  if (!SERVICE_KEY || !PUBLISHABLE_KEY || !SUPABASE_URL) {
    console.error("Required Supabase environment variables are missing.");
    return json({ error: "Service temporarily unavailable" }, 503, origin);
  }
  if (req.headers.get("apikey") !== PUBLISHABLE_KEY) return json({ error: "Unauthorized" }, 401, origin);

  if (Number(req.headers.get("content-length") ?? "0") > 8192) {
    return json({ error: "Payload too large" }, 413, origin);
  }

  try {
    const raw = await req.text();
    if (raw.length > 8192) return json({ error: "Payload too large" }, 413, origin);
    const body = JSON.parse(raw) as Record<string, unknown>;
    const action = body.action;

    if (action === "lead" && typeof body.website === "string" && body.website.trim()) {
      return json({ ok: true }, 200, origin);
    }

    const ip = clientIp(req);
    if (!ip) return json({ error: "Unable to identify request source" }, 503, origin);
    const ipHash = await hashIp(ip);

    if (action === "lead") {
      const name = typeof body.name === "string" ? body.name.trim() : "";
      const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
      const phone = typeof body.phone === "string" ? body.phone.trim() : "";
      const message = typeof body.message === "string" ? body.message.trim() : "";
      const validEmail = /^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$/i.test(email);

      if (name.length < 1 || name.length > 120 || !validEmail ||
          email.length > 254 || phone.length > 40 ||
          message.length < 1 || message.length > 6000) {
        return json({ error: "Please check the form fields" }, 400, origin);
      }

      const limit = await postgrest("rpc/consume_public_intake_limit", {
        p_ip_hash: ipHash, p_action: "lead", p_window_seconds: 3600, p_max_requests: 3,
      });
      if (!limit.ok) {
        console.error("Lead rate-limit check failed:", limit.error);
        return json({ error: "Service temporarily unavailable" }, 503, origin);
      }
      if (limit.data !== true) {
        return json({ error: "Too many requests. Please try again later." }, 429, origin, { "Retry-After": "3600" });
      }

      const inserted = await postgrest("site_leads", { name, email, phone, message }, "return=minimal");
      if (!inserted.ok) {
        console.error("Lead insert failed:", inserted.error);
        return json({ error: "Unable to submit request" }, 500, origin);
      }
      return json({ ok: true }, 200, origin);
    }

    if (action === "view") {
      const pagePath = typeof body.page_path === "string" ? body.page_path : "";
      if (!pagePath.startsWith("/") || pagePath.length > 500 || /[\u0000-\u001f]/.test(pagePath)) {
        return json({ error: "Invalid page path" }, 400, origin);
      }

      const limit = await postgrest("rpc/consume_public_intake_limit", {
        p_ip_hash: ipHash, p_action: "view", p_window_seconds: 60, p_max_requests: 40,
      });
      if (!limit.ok) {
        console.error("Page-view rate-limit check failed:", limit.error);
        return json({ error: "Service temporarily unavailable" }, 503, origin);
      }
      if (limit.data !== true) return json({ error: "Rate limit exceeded" }, 429, origin, { "Retry-After": "60" });

      const inserted = await postgrest("site_page_views", { page_path: pagePath }, "return=minimal");
      if (!inserted.ok) {
        console.error("Page-view insert failed:", inserted.error);
        return json({ error: "Unable to record page view" }, 500, origin);
      }
      return json({ ok: true }, 200, origin);
    }

    return json({ error: "Unknown action" }, 400, origin);
  } catch (error) {
    console.error("Public intake request failed:", error instanceof Error ? error.message : "Unknown error");
    return json({ error: "Invalid request" }, 400, origin);
  }
});
