import test from "node:test";
import assert from "node:assert/strict";
import gate from "../../netlify/edge-functions/partner-access.js";
import login from "../../netlify/edge-functions/partner-login.js";
import hash from "../../netlify/lib/demo-password-hash.js";

const origin = "https://korshi-partners.netlify.app";
const context = { next() { throw new Error("Unauthorized request reached the application"); } };

test("gate protects pages, assets, API and direct function paths", async () => {
  for (const path of ["/", "/feed", "/_next/static/app.js", "/.netlify/functions/server", "/api/ai"]) {
    const response = await gate(new Request(origin + path), context);
    assert.match(await response.text(), /Пароль доступа/);
    assert.equal(response.headers.get("cache-control"), "private, no-store");
  }
});

test("the published password hash cannot be used as a session cookie", async () => {
  const response = await gate(new Request(origin, { headers: { cookie: `__Host-korshi-partner=${hash}` } }), context);
  assert.match(await response.text(), /Пароль доступа/);
});

test("wrong passwords and cross-origin login are rejected", async () => {
  for (const [source, status] of [[origin, 401], ["https://other.example", 403]]) {
    const response = await login(new Request(origin + "/__partner-access", {
      method: "POST", headers: { origin: source }, body: "password=wrong",
    }));
    assert.equal(response.status, status);
    assert.equal(response.headers.get("set-cookie"), null);
  }
});

test("after rotation, only a signed session from the new password grants access", async (t) => {
  const testPassword = "test-only-password";
  globalThis.Netlify = { env: { get: () => `${testPassword}:${"ab".repeat(32)}` } };
  t.after(() => { delete globalThis.Netlify; });

  const rawCookie = new Request(origin, { headers: { cookie: `__Host-korshi-partner=${testPassword}` } });
  assert.match(await (await gate(rawCookie, context)).text(), /Пароль доступа/);

  const response = await login(new Request(origin + "/__partner-access", {
    method: "POST", headers: { origin }, body: new URLSearchParams({ password: testPassword }),
  }));
  assert.equal(response.status, 303);
  const setCookie = response.headers.get("set-cookie");
  assert.doesNotMatch(setCookie, /test-only-password/);
  const cookie = setCookie.split(";", 1)[0];
  const result = await gate(new Request(origin, { headers: { cookie } }), { next: async () => new Response("site") });
  assert.equal(await result.text(), "site");
});

test("unauthenticated writes never reach the application", async () => {
  const response = await gate(new Request(origin + "/api/ai", { method: "POST" }), context);
  assert.equal(response.status, 401);
});
