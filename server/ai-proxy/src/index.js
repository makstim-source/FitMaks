// ShapeForge AI proxy.
//
// The app calls POST /v1/models/<route>:generateContent with a Gemini request body.
// This Worker checks the app token, limits requests per device (a minute and a day) and per IP, maps the
// route to the Gemini model set in wrangler.toml and forwards the body unchanged.
// The Gemini key lives only here (secret GEMINI_API_KEY), never in the app.
// Request and response bodies are passed through as bytes: never parsed, never logged.
//
// GET  /v1/access - list of accounts with permanent Pro (salted hashes; the app compares its own hash on the phone).
// POST /v1/access - a TestFlight build claims a free place on that list, once, while enrollment is open.

import { DurableObject } from "cloudflare:workers";

const ROUTE = /^\/v1\/models\/([a-z]+):generateContent$/;
const MAX_BODY_BYTES = 12 * 1024 * 1024;
const GEMINI_BASE = "https://generativelanguage.googleapis.com/v1beta/models/";

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === "/health") {
      return new Response('{"ok":true}', { headers: { "content-type": "application/json" } });
    }

    if (url.pathname === "/v1/access") {
      return handleAccess(request, env);
    }

    const match = url.pathname.match(ROUTE);
    if (!match) {
      return errorResponse(404, "Not found.");
    }
    if (request.method !== "POST") {
      return errorResponse(405, "Use POST.");
    }
    if (!env.APP_TOKEN || !env.GEMINI_API_KEY) {
      return errorResponse(503, "The AI service is not configured yet. Please try again later.");
    }
    if (!(await sameSecret(request.headers.get("x-app-token") || "", env.APP_TOKEN))) {
      return errorResponse(401, "This app version is not allowed. Please update ShapeForge.");
    }

    const model = modelFor(match[1], env);
    if (!model) {
      return errorResponse(404, "Unknown AI route.");
    }

    const declaredLength = Number(request.headers.get("content-length") || "0");
    if (declaredLength > MAX_BODY_BYTES) {
      return errorResponse(413, "The photos are too large. Please try fewer photos.");
    }

    const ip = request.headers.get("cf-connecting-ip") || "unknown";
    const device = (request.headers.get("x-device-id") || "").slice(0, 64) || "ip:" + ip;
    const [byDevice, byIp] = await Promise.all([
      env.DEVICE_LIMIT.limit({ key: device }),
      env.IP_LIMIT.limit({ key: ip }),
    ]);
    if (!byDevice.success || !byIp.success) {
      return errorResponse(429, "Too many AI requests. Please wait a minute and try again.");
    }

    const [body, dayAllowed] = await Promise.all([request.arrayBuffer(), withinDayLimit(device, env)]);
    if (!dayAllowed) {
      return errorResponse(429, "You have reached today's AI limit. Please try again tomorrow.");
    }
    if (body.byteLength === 0) {
      return errorResponse(400, "Empty request.");
    }
    if (body.byteLength > MAX_BODY_BYTES) {
      return errorResponse(413, "The photos are too large. Please try fewer photos.");
    }

    let upstream;
    try {
      upstream = await fetch(GEMINI_BASE + model + ":generateContent", {
        method: "POST",
        headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
        body,
      });
    } catch {
      return errorResponse(502, "The AI service did not answer. Please try again.");
    }

    return new Response(upstream.body, {
      status: upstream.status,
      headers: {
        "content-type": upstream.headers.get("content-type") || "application/json",
        "cache-control": "no-store",
      },
    });
  },
};

const ACCESS_KEY = "accounts";
const ACCOUNT_HASH = /^[0-9a-f]{64}$/;

async function handleAccess(request, env) {
  if (request.method !== "GET" && request.method !== "POST") {
    return errorResponse(405, "Use GET or POST.");
  }
  if (!env.APP_TOKEN || !env.ACCESS) {
    return errorResponse(503, "The access list is not configured yet.");
  }
  if (!(await sameSecret(request.headers.get("x-app-token") || "", env.APP_TOKEN))) {
    return errorResponse(401, "This app version is not allowed. Please update ShapeForge.");
  }
  const ip = request.headers.get("cf-connecting-ip") || "unknown";
  if (!(await env.IP_LIMIT.limit({ key: "access:" + ip })).success) {
    return errorResponse(429, "Too many requests. Please wait a minute and try again.");
  }

  const accounts = (await env.ACCESS.get(ACCESS_KEY, "json")) || [];
  const enrollment = enrollmentOpen(accounts, env);
  if (request.method === "GET") {
    // The list almost never changes: the phone may keep it for a day.
    return accessResponse({ accounts, enrollment }, "private, max-age=86400");
  }

  let account = "";
  try {
    account = (await request.json()).account;
  } catch {
    return errorResponse(400, "Bad request.");
  }
  if (typeof account !== "string" || !ACCOUNT_HASH.test(account)) {
    return errorResponse(400, "Bad account.");
  }
  if (!accounts.includes(account)) {
    if (!enrollment) {
      return errorResponse(403, "Enrollment is closed.");
    }
    accounts.push(account);
    await env.ACCESS.put(ACCESS_KEY, JSON.stringify(accounts));
  }
  return accessResponse({ accounts, enrollment: enrollmentOpen(accounts, env) }, "no-store");
}

// Open until ACCESS_ENROLL_UNTIL and only while fewer than ACCESS_PLACES accounts are on the list.
function enrollmentOpen(accounts, env) {
  const until = Date.parse(env.ACCESS_ENROLL_UNTIL || "");
  return accounts.length < Number(env.ACCESS_PLACES || "0") && Date.now() < until;
}

function accessResponse(body, cacheControl) {
  return new Response(JSON.stringify(body), {
    headers: { "content-type": "application/json", "cache-control": cacheControl },
  });
}

// Counts one device's AI requests for the current UTC day and forgets the device an hour after the day is over.
export class DeviceDay extends DurableObject {
  async take(limit) {
    const today = new Date().toISOString().slice(0, 10);
    const saved = await this.ctx.storage.get("day");
    const used = saved && saved.date === today ? saved.used : 0;
    if (used >= limit) {
      return false;
    }
    await this.ctx.storage.put("day", { date: today, used: used + 1 });
    if (used === 0) {
      await this.ctx.storage.setAlarm(Date.parse(today) + 25 * 60 * 60 * 1000);
    }
    return true;
  }

  async alarm() {
    await this.ctx.storage.deleteAll();
  }
}

// If the counter fails or does not answer in time (an outage, its own free daily limit), the request goes
// through: the limits per minute still hold, and AI must not depend on a counter.
async function withinDayLimit(device, env) {
  const limit = Number(env.DEVICE_DAY_LIMIT || "0");
  if (!env.DEVICE_DAY || !(limit > 0)) {
    return true;
  }
  try {
    const counter = env.DEVICE_DAY.get(env.DEVICE_DAY.idFromName(device));
    return await Promise.race([counter.take(limit), scheduler.wait(1500).then(() => true)]);
  } catch (error) {
    console.error("day limit unavailable:", error?.message);
    return true;
  }
}

function modelFor(route, env) {
  const models = {
    food: env.FOOD_MODEL,
    general: env.GENERAL_MODEL,
  };
  const model = models[route];
  return typeof model === "string" && /^[a-z0-9.\-]+$/.test(model) ? model : null;
}

// Compares two strings in constant time by comparing their SHA-256 digests.
async function sameSecret(given, expected) {
  const encoder = new TextEncoder();
  const [a, b] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(given)),
    crypto.subtle.digest("SHA-256", encoder.encode(expected)),
  ]);
  return crypto.subtle.timingSafeEqual(a, b);
}

// Same shape as a Gemini error, so the app shows the message as it already does.
function errorResponse(status, message) {
  return new Response(JSON.stringify({ error: { code: status, message } }), {
    status,
    headers: { "content-type": "application/json", "cache-control": "no-store" },
  });
}
