import { accessHeaders as headers, accessSettings, cookieName, createSession, form, sessionSeconds, validPassword } from "../lib/partner-access.js";

export default async function partnerLogin(request) {
  if (request.method === "GET" || request.method === "HEAD") return form();
  if (request.method !== "POST") return new Response("Method Not Allowed", { status: 405, headers });
  if (request.headers.get("origin") !== new URL(request.url).origin) return new Response("Forbidden", { status: 403, headers });
  if (Number(request.headers.get("content-length") || 0) > 1024) return new Response("Too large", { status: 413, headers });

  const body = await request.text();
  if (body.length > 1024) return new Response("Too large", { status: 413, headers });
  const password = new URLSearchParams(body).get("password");
  const settings = accessSettings();
  if (!(await validPassword(password, settings))) return form(true);

  const session = await createSession(password, settings);
  return new Response(null, {
    status: 303,
    headers: {
      ...headers,
      location: "/",
      "set-cookie": `${cookieName}=${session}; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=${sessionSeconds}`,
    },
  });
}

export const config = {
  path: "/__partner-access",
  rateLimit: { windowLimit: 5, windowSize: 60, aggregateBy: ["ip", "domain"] },
};
