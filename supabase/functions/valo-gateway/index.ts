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
  const pathname = url.pathname.replace(/\/+$/, "") || "/";
  const prefixIndex = pathname.lastIndexOf(prefix);
  let route = prefixIndex >= 0
    ? pathname.slice(prefixIndex + prefix.length)
    : pathname;
  route = route.replace(/\/+$/, "") || "/";
  // Supabase's function wrapper may expose either the full invoke path or
  // the function-relative path. Normalize both forms before route matching.
  if (route.endsWith("/scan/multi")) route = "/scan/multi";
  else if (route.endsWith("/scan")) route = "/scan";
  else if (route.endsWith("/games")) route = "/games";
  else if (route.endsWith("/editions")) route = "/editions";
  else if (route.endsWith("/cards/search")) route = "/cards/search";
  else {
    const cardSuffix = route.match(/\/cards\/(\d+)(\/prices)?$/);
    if (cardSuffix) route = "/cards/" + cardSuffix[1] + (cardSuffix[2] ?? "");
  }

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
      const upstream = await callValo(endpoint, apiKey, {
        method: "POST",
        body: outgoing,
      });
      console.log(JSON.stringify({
        event: "valo_upstream_response",
        route,
        upstream_path: endpoint,
        status: upstream.status,
        request_id: upstream.headers.get("x-request-id"),
      }));
      return await proxyResponse(upstream);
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
    for (const key of ["game", "language", "q", "cursor", "page_size"]) {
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

  // Public app routes mirror Valo.Data: /cards/{id} and /cards/{id}/prices.
  const cardRoute = route.match(/^\/cards\/(\d+)(\/prices)?$/);
  if (request.method === "GET" && cardRoute) {
    const cardId = cardRoute[1];
    const suffix = cardRoute[2] ?? "";
    try {
      return await proxyResponse(await callValo("/data/v1/cards/" + cardId + suffix, apiKey));
    } catch {
      return json({ error: "valo_unavailable", message: "ValoTCG could not be reached." }, 502);
    }
  }

  console.warn(JSON.stringify({ event: "gateway_route_not_found", method: request.method, pathname: url.pathname, route }));
  return json({ error: "gateway_route_not_found", message: "CardArena gateway route was not matched.", method: request.method, path: url.pathname, normalized_route: route }, 404);
});

export default { fetch: handler };
