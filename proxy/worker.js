// Optional proxy (Cloudflare Worker). Needed only when the watch shows
// "Unknown data format" ("Невідомий формат даних"). It wraps the API response in a {"days": [...]} object,
// which any Garmin firmware parses without trouble.
//
// Deploy: dash.cloudflare.com -> Workers -> Create -> paste this code -> Deploy.
// Then in the app settings (Garmin Connect) set "API URL" ("Адреса API") to:
//   https://<your-worker>.workers.dev
export default {
  async fetch(request) {
    const url = new URL(request.url);
    const queue = url.searchParams.get("queue") || "3.2";
    const upstream = "https://be-svitlo.oe.if.ua/schedule-by-queue?queue=" + encodeURIComponent(queue);
    const r = await fetch(upstream, { headers: { "accept": "application/json" } });
    if (!r.ok) {
      return new Response(JSON.stringify({ error: r.status }), {
        status: 502,
        headers: { "content-type": "application/json" },
      });
    }
    const days = await r.json();
    return new Response(JSON.stringify({ days }), {
      headers: { "content-type": "application/json", "cache-control": "max-age=300" },
    });
  },
};
