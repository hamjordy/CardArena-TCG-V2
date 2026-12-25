import { withSupabase } from "npm:@supabase/server@1";

const VALO_BASE = "https://api.valotcg.com";
const MAX_IMAGE_BYTES = 8 * 1024 * 1024;
const MIME_TYPES = new Set(["image/jpeg", "image/png", "image/webp"]);
const LANGUAGES = new Set(["en", "fr", "ja", "zh", "de", "es", "it", "pt"]);

function json(body: unknown, status = 200) {
  return Response.json(body, { status });
}

function validGame(value: string | null): value is string {
  return !!value && value.length <= 40 && /^[a-z0-9-]+$/.test(value);
}

function safeUpstreamHeaders(response: Response): Headers {
  const headers = new Headers({
    "content-type": response.headers.get("content-type") ?? "application/json",
  });
  for (const name of ["x-credits-used", "x-request-id", "retry-after"]) {
    const value = response.headers.get(name);
    if (value) headers.set(name, value);
  }
  return headers;
}

async function callValo(path: string, apiKey: string, init: RequestInit = {}): Promise<Response> {
  return await fetch(VALO_BASE + path, {
    ...init,
    headers: {
      authorization: "Bearer " + apiKey,
      accept: "application/json",
      ...(init.headers ?? {}),
    },
    signal: AbortSignal.timeout(35_000),
  });
}

async function proxyResponse(upstream: Response): Promise<Response> {
  return new Response(await upstream.arrayBuffer(), {
    status: upstream.status,
    headers: safeUpstreamHeaders(upstream),
  });
}

const handler = withSupabase({ auth: "user" }, async (request: Request) => {
  const apiKey = Deno.env.get("VALO_API_KEY");
  if (!apiKey) {
    return json({
      error: "backend_not_configured",
      message: "ValoTCG is not configured on the server.",
    }, 503);
  }

  const url = new URL(request.url);
  const prefix = "/functions/v1/valo-gateway";
  const route = (url.pathname.startsWith(prefix) ? url.pathname.slice(prefix.length) : url.pathname)
    .replace(/\/+$/, "") || "/";

  if (route === "/health" && request.method === "GET") {
    return json({ status: "ok", provider: "ValoTCG", gateway: "ready" });
  }

  if ((route === "/scan" || route === "/scan/multi") && request.method === "POST") {
    let incoming: FormData;
    try {
      incoming = await request.formData();
    } catch {
      return json({ error: "invalid_multipart", message: "Send the image as multipart/form-data." }, 400);
    }

    const image = incoming.get("image");
    const game = incoming.get("game");
    const language = incoming.get("language");

    if (!(image instanceof File)) return json({ error: "image_required" }, 400);
    if (!MIME_TYPES.has(image.type)) {
      return json({ error: "unsupported_image_type", allowed: [...MIME_TYPES] }, 415);
    }
    if (image.size === 0 || image.size > MAX_IMAGE_BYTES) {
      return json({ error: "invalid_image_size", maximum_bytes: MAX_IMAGE_BYTES }, 413);
    }
    if (typeof game !== "string" || !validGame(game)) {
      return json({ error: "valid_game_required" }, 400);
    }
    if (language !== null && (typeof language !== "string" || !LANGUAGES.has(language))) {
      return json({ error: "unsupported_language", allowed: [...LANGUAGES] }, 400);
    }

    const outgoing = new FormData();
    outgoing.set("image", image, image.name || "card-image");
    outgoing.set("game", game);
    if (typeof language === "string") outgoing.set("language", language);

    try {
      const endpoint = route === "/scan/multi"
        ? "/vision/v1/scans/multi"
        : "/vision/v1/scans";
      return await proxyResponse(await callValo(endpoint, apiKey, {
        method: "POST",
        body: outgoing,
      }));
    } catch {
      return json({
        error: "valo_unavailable",
        message: "ValoTCG could not be reached. Try again shortly.",
      }, 502);
    }
  }

  if (request.method === "GET" && route === "/games") {
    try {
      return await proxyResponse(await callValo("/data/v1/games", apiKey));
    } catch {
      return json({ error: "valo_unavailable" }, 502);
    }
  }

  if (request.method === "GET" && route === "/editions") {
    const params = new URLSearchParams();
    for (const key of ["game", "language", "cursor", "page_size"]) {
      const value = url.searchParams.get(key);
      if (value) params.set(key, value);
    }
    if (params.has("game") && !validGame(params.get("game"))) {
      return json({ error: "invalid_game" }, 400);
    }
    if (params.has("language") && !LANGUAGES.has(params.get("language")!)) {
      return json({ error: "unsupported_language" }, 400);
    }
    try {
      return await proxyResponse(await callValo("/data/v1/editions?" + params, apiKey));
    } catch {
      return json({ error: "valo_unavailable" }, 502);
    }
  }

  if (request.method === "GET" && route === "/cards/search") {
    const params = new URLSearchParams();
    const game = url.searchParams.get("game");
    const query = url.searchParams.get("q");
    const language = url.searchParams.get("language");
    const editionId = url.searchParams.get("edition_id");
    const pageSize = url.searchParams.get("page_size");
    const cursor = url.searchParams.get("cursor");

    if (!validGame(game)) return json({ error: "valid_game_required" }, 400);
    if (query && query.length > 80) return json({ error: "query_too_long" }, 400);
    if (language && !LANGUAGES.has(language)) return json({ error: "unsupported_language" }, 400);
    if (editionId && !/^\d+$/.test(editionId)) return json({ error: "invalid_edition_id" }, 400);
    if (pageSize && (!/^\d+$/.test(pageSize) || Number(pageSize) < 1 || Number(pageSize) > 100)) {
      return json({ error: "invalid_page_size" }, 400);
    }

    params.set("game", game);
    for (const [key, value] of [
      ["q", query],
      ["language", language],
      ["edition_id", editionId],
      ["page_size", pageSize],
      ["cursor", cursor],
    ] as const) {
      if (value) params.set(key, value);
    }

    try {
      return await proxyResponse(await callValo("/data/v1/cards?" + params, apiKey));
    } catch {
      return json({ error: "valo_unavailable" }, 502);
    }
  }

  const cardParts = route.split("/");
  if (
    request.method === "GET" &&
    (cardParts.length === 2 || (cardParts.length === 3 && cardParts[2] === "prices")) &&
    cardParts[0] === "" &&
    /^\d+$/.test(cardParts[1])
  ) {
    const cardId = cardParts[1];
    const suffix = cardParts[2] === "prices" ? "/prices" : "";
    try {
      return await proxyResponse(await callValo("/data/v1/cards/" + cardId + suffix, apiKey));
    } catch {
      return json({ error: "valo_unavailable" }, 502);
    }
  }

  return json({ error: "not_found" }, 404);
});

export default { fetch: handler };
