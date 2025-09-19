export default async () => {
  return new Response(
    JSON.stringify({
      hasToken: Boolean(process.env.REPLICATE_API_TOKEN),
      preview: process.env.REPLICATE_API_TOKEN
        ? process.env.REPLICATE_API_TOKEN.slice(0, 6) + "...(hidden)"
        : null,
    }),
    { status: 200, headers: { "Content-Type": "application/json" } }
  );
};
