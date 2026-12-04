// ShapeForge AI proxy.
//
// The app calls POST /v1/models/<route>:generateContent with a Gemini request body.
// This Worker checks the app token, limits requests per device and per IP, maps the
// route to the Gemini model set in wrangler.toml and forwards the body unchanged.
// The Gemini key lives only here (secret GEMINI_API_KEY), never in the app.
// Request and response bodies are passed through as bytes: never parsed, never logged.

const ROUTE = /^\/v1\/models\/([a-z]+):generateContent$/;
const MAX_BODY_BYTES = 12 * 1024 * 1024;
const GEMINI_BASE = "https://generativelanguage.googleapis.com/v1beta/models/";

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (url.pathname === "/health") {
      return new Response('{"ok":true}', { headers: { "content-type": "application/json" } });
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

    const body = await request.arrayBuffer();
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
