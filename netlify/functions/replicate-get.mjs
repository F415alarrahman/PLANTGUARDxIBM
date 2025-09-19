export default async (req) => {
  if (req.method === "OPTIONS")
    return new Response(null, { status: 204, headers: cors() });
  if (req.method !== "GET") return json({ error: "Method not allowed" }, 405);

  const token = process.env.REPLICATE_API_TOKEN;
  if (!token) return json({ error: "Missing REPLICATE_API_TOKEN" }, 500);

  try {
    const url = new URL(req.url);
    const id = url.searchParams.get("id");
    if (!id) return json({ error: "Missing id" }, 400);

    const r = await fetch(`https://api.replicate.com/v1/predictions/${id}`, {
      headers: {
        // >>> Replicate pakai Token, bukan Bearer
        Authorization: `Token ${token}`,
      },
    });

    const text = await r.text();
    if (!r.ok) {
      return json({ error: "Replicate get failed", detail: text }, r.status);
    }

    // Proxy-kan JSON dari Replicate apa adanya
    return new Response(text, {
      status: 200,
      headers: { "Content-Type": "application/json", ...cors() },
    });
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
};

function cors() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "GET, OPTIONS",
  };
}
function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...cors() },
  });
}
