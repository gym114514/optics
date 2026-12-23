// Cloudflare Worker + KV Global Minimal-Solution Leaderboard for Optics Lab
// Deploy free on Cloudflare Workers: bind a KV namespace named `OPTICS_LB`
// Endpoints:
//   GET  /v1/leaderboard?chamber_id=<cid>&limit=25
//   POST /v1/submit   { chamber_id, player_id, name, used, par, code }

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
};

function jsonResp(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json; charset=utf-8", ...CORS },
  });
}

export default {
  async fetch(request, env) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS });
    }
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/v1/leaderboard") {
      const cid = (url.searchParams.get("chamber_id") || "").slice(0, 64);
      const limit = Math.min(50, Math.max(1, parseInt(url.searchParams.get("limit") || "25", 10)));
      if (!cid) return jsonResp({ error: "missing chamber_id" }, 400);
      const raw = await env.OPTICS_LB.get(`lb:${cid}`);
      const list = raw ? JSON.parse(raw) : [];
      const top = list.slice(0, limit);
      return jsonResp({
        chamber_id: cid,
        world_best: top.length ? top[0].used : 0,
        total_players: list.length,
        top,
      });
    }

    if (request.method === "POST" && url.pathname === "/v1/submit") {
      let body;
      try {
        body = await request.json();
      } catch {
        return jsonResp({ error: "invalid json" }, 400);
      }
      const cid = String(body.chamber_id || "").slice(0, 64);
      const pid = String(body.player_id || "").slice(0, 48);
      const name = String(body.name || "匿名研究员").trim().slice(0, 18) || "匿名研究员";
      const used = parseInt(body.used, 10);
      const code = String(body.code || "").slice(0, 2048);
      if (!cid || !pid || !Number.isFinite(used) || used < 1 || used > 64) {
        return jsonResp({ error: "invalid payload" }, 400);
      }

      const key = `lb:${cid}`;
      const raw = await env.OPTICS_LB.get(key);
      const list = raw ? JSON.parse(raw) : [];
      const now = Math.floor(Date.now() / 1000);
      const idx = list.findIndex((r) => r.player_id === pid);
      if (idx >= 0) {
        if (used <= list[idx].used) {
          list[idx] = { player_id: pid, name, used, code, ts: now };
        } else {
          list[idx].name = name;
        }
      } else {
        list.push({ player_id: pid, name, used, code, ts: now });
      }
      list.sort((a, b) => (a.used !== b.used ? a.used - b.used : a.ts - b.ts));
      const trimmed = list.slice(0, 200);
      await env.OPTICS_LB.put(key, JSON.stringify(trimmed));

      return jsonResp({
        chamber_id: cid,
        world_best: trimmed.length ? trimmed[0].used : used,
        total_players: trimmed.length,
        top: trimmed.slice(0, 25),
      });
    }

    return jsonResp({ ok: true, service: "optics-lab-leaderboard" });
  },
};
