import legacyHash from "./demo-password-hash.js";

export const cookieName = "__Host-korshi-partner";
export const sessionSeconds = 86400;
const textEncoder = new TextEncoder();

export function accessSettings() {
  const config = globalThis.Netlify?.env.get("KORSHI_PARTNER_ACCESS");
  if (config === undefined) return { legacy: true };
  const match = /^([A-Za-z0-9_-]{6,128}):([a-f0-9]{64})$/.exec(config);
  return match ? { password: match[1], sessionKey: match[2] } : {};
}

function equal(left, right) {
  if (left.length !== right.length) return false;
  let difference = 0;
  for (let i = 0; i < left.length; i++) difference |= left.charCodeAt(i) ^ right.charCodeAt(i);
  return difference === 0;
}

function toHex(bytes) {
  return Array.from(new Uint8Array(bytes), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

export async function validPassword(value, settings) {
  if (!value || value.length > 128) return false;
  if (settings.legacy) {
    const digest = await crypto.subtle.digest("SHA-256", textEncoder.encode(value));
    return equal(toHex(digest), legacyHash);
  }
  return settings.password !== undefined && equal(value, settings.password);
}

async function sign(expires, { password, sessionKey }) {
  const key = await crypto.subtle.importKey("raw", textEncoder.encode(sessionKey), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const payload = textEncoder.encode(`korshi:${expires}:${password}`);
  return toHex(await crypto.subtle.sign("HMAC", key, payload));
}

export async function createSession(password, settings) {
  if (settings.legacy) return password;
  const expires = Math.floor(Date.now() / 1000) + sessionSeconds;
  return `${expires}.${await sign(expires, settings)}`;
}

export async function validSession(value, settings) {
  if (settings.legacy) return validPassword(value, settings);
  if (!value || !settings.sessionKey) return false;
  const session = /^(\d{10})\.([a-f0-9]{64})$/.exec(value);
  return Boolean(session && Number(session[1]) > Date.now() / 1000 && equal(session[2], await sign(session[1], settings)));
}

export const accessHeaders = {
  "cache-control": "private, no-store",
  "content-type": "text/html; charset=utf-8",
  "x-robots-tag": "noindex, nofollow",
  "content-security-policy": "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'",
};

export function form(error = false) {
  return new Response(`<!doctype html><html lang="ru"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Вход · Korshi</title>
<style>*{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;background:#f5f7fa;color:#172338;font:16px system-ui;padding:24px}main{width:100%;max-width:400px;padding:32px;border:1px solid #dbe1e8;border-radius:20px;background:white}h1{margin:0 0 12px}p{line-height:1.5;color:#45546b}label{display:block;margin:24px 0 8px}input,button{width:100%;min-height:48px;border-radius:10px;font:inherit}input{border:1px solid #738096;padding:12px}button{margin-top:16px;border:0;background:#174bb8;color:white;cursor:pointer}:focus-visible{outline:3px solid #2970e8;outline-offset:3px}.error{color:#a31818}</style>
<main><h1>Korshi</h1><p>Закрытый доступ для партнёров. Введите пароль, чтобы открыть сайт.</p>${error ? '<p class="error" role="alert">Неверный пароль. Попробуйте ещё раз.</p>' : ""}<form method="post" action="/__partner-access"><label for="password">Пароль доступа</label><input id="password" name="password" type="password" autocomplete="current-password" required maxlength="128" autofocus><button type="submit">Войти</button></form></main></html>`, { status: error ? 401 : 200, headers: accessHeaders });
}
