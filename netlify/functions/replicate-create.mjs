export default async (req) => {
  if (req.method === "OPTIONS")
    return new Response(null, { status: 204, headers: cors() });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const token = process.env.REPLICATE_API_TOKEN;
  if (!token) return json({ error: "Missing REPLICATE_API_TOKEN" }, 500);

  try {
    const {
      owner,
      name,
      prompt,
      temperature = 0.2,
      max_new_tokens = 250,
    } = await req.json();

    const r = await fetch(
      `https://api.replicate.com/v1/models/${owner}/${name}/predictions`,
      {
        method: "POST",
        headers: {
          // >>> Replicate pakai Token, bukan Bearer
          Authorization: `Token ${token}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          input: {
            prompt,
            temperature,
            max_new_tokens,
            stop: ["}\n", "}\r\n", "}\r", "} "],
          },
        }),
      }
    );

    const text = await r.text();
    if (!r.ok) {
      return json({ error: "Replicate create failed", detail: text }, r.status);
    }

    const created = JSON.parse(text);
    return json({ id: created.id }); // balikin ID saja, client yang polling
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
};

function cors() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
  };
}
function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", ...cors() },
  });
}
