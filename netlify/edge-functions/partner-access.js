import passwordHash from "../lib/demo-password-hash.js";

const cookieName = "__Host-korshi-partner";
const headers = {
  "cache-control": "private, no-store",
  "content-type": "text/html; charset=utf-8",
  "x-robots-tag": "noindex, nofollow",
  "content-security-policy": "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'",
};

async function valid(value) {
  if (!value || value.length > 128) return false;
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  const hex = Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
  let difference = 0;
  for (let i = 0; i < hex.length; i++) difference |= hex.charCodeAt(i) ^ passwordHash.charCodeAt(i);
  return difference === 0;
}

function form(error = false) {
  return new Response(`<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Вход · Korshi</title>
<style>*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:#f5f7fa;color:#172338;font:16px system-ui;padding:24px}main{width:100%;max-width:400px;padding:32px;border:1px solid #dbe1e8;border-radius:20px;background:white}h1{margin:0 0 12px}p{line-height:1.5;color:#45546b}label{display:block;margin:24px 0 8px}input,button{width:100%;min-height:48px;border-radius:10px;font:inherit}input{border:1px solid #738096;padding:12px}button{margin-top:16px;border:0;background:#174bb8;color:white;cursor:pointer}:focus-visible{outline:3px solid #2970e8;outline-offset:3px}.error{color:#a31818}</style>
<main><h1>Korshi</h1><p>Закрытый доступ для партнёров. Введите пароль, чтобы открыть сайт.</p>${error ? '<p class="error" role="alert">Неверный пароль. Попробуйте ещё раз.</p>' : ""}<form method="post" action="/__partner-access"><label for="password">Пароль доступа</label><input id="password" name="password" type="password" autocomplete="current-password" required maxlength="128" autofocus><button type="submit">Войти</button></form></main></html>`, { status: error ? 401 : 200, headers });
}

export default async function partnerAccess(request, context) {
  const url = new URL(request.url);
  if (url.pathname === "/__partner-access" && request.method === "POST") {
    if (request.headers.get("origin") !== url.origin) return new Response("Forbidden", { status: 403, headers });
    if (Number(request.headers.get("content-length") || 0) > 1024) return new Response("Too large", { status: 413, headers });
    const body = await request.text();
    if (body.length > 1024) return new Response("Too large", { status: 413, headers });
    const password = new URLSearchParams(body).get("password");
    if (!(await valid(password))) return form(true);
    return new Response(null, { status: 303, headers: { ...headers, location: "/", "set-cookie": `${cookieName}=${password}; Path=/; HttpOnly; Secure; SameSite=Lax; Max-Age=86400` } });
  }
  const cookies = request.headers.get("cookie") || "";
  const value = cookies.split(";").map((part) => part.trim()).find((part) => part.startsWith(`${cookieName}=`))?.slice(cookieName.length + 1);
  if (await valid(value)) {
    const response = await context.next();
    response.headers.set("cache-control", "private, no-store");
    response.headers.set("x-robots-tag", "noindex, nofollow");
    return response;
  }
  if (request.method !== "GET" && request.method !== "HEAD") return new Response("Unauthorized", { status: 401, headers });
  return form();
}

export const config = { path: "/*" };
