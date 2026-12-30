import express from "express";
import type { AddressInfo } from "node:net";
import type { Server } from "node:http";
import { afterEach, describe, expect, it, vi } from "vitest";
import { callerKey, signInRateLimiter } from "../src/middleware/rateLimiter.js";
import { createSignInLinksRouter } from "../src/modules/sign-in-links/routes.js";

const CODE = "a".repeat(32);
const USER = "4b6f3c1e-6f5d-5c3a-9f0e-2d1c0b9a8e7f";
const token = { user_id: USER, token_hash: "hashed", type: "magiclink" as const };

let server: Server | undefined;
afterEach(() => server?.close());

async function serve(redeem: (code: string) => Promise<typeof token | null>) {
  const app = express();
  app.use(express.json());
  app.use("/redeem-limited", signInRateLimiter, createSignInLinksRouter(() => ({ redeem })));
  app.use(createSignInLinksRouter(() => ({ redeem })));
  server = await new Promise<Server>((resolve) => {
    const listening = app.listen(0, "127.0.0.1", () => resolve(listening));
  });
  const base = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  return (body: unknown, path = "/redeem", headers: Record<string, string> = {}) =>
    fetch(base + path, { method: "POST", headers: { "content-type": "application/json", ...headers }, body: JSON.stringify(body) });
}

describe("POST /auth/sign-in-links/redeem", () => {
  it("answers with the token only, never cached", async () => {
    const post = await serve(async () => token);
    const response = await post({ code: CODE });
    expect(response.status).toBe(200);
    expect(response.headers.get("cache-control")).toBe("no-store");
    expect(await response.json()).toMatchObject({ ok: true, data: { token_hash: "hashed", type: "magiclink" } });
  });

  it("does not say whose link it is", async () => {
    const post = await serve(async () => token);
    expect(await (await post({ code: CODE })).text()).not.toContain(USER);
  });

  it("is a 410 for a link nobody owns", async () => {
    const post = await serve(async () => null);
    const response = await post({ code: CODE });
    expect(response.status).toBe(410);
    expect(await response.json()).toMatchObject({ ok: false, error: { code: "SIGN_IN_LINK_INVALID" } });
  });

  it.each([[{}], [{ code: "short" }], [{ code: `${CODE}a` }], [{ code: "/".repeat(32) }]])("rejects %j without looking it up", async (body) => {
    const redeem = vi.fn(async () => token);
    const post = await serve(redeem);
    expect((await post(body)).status).toBe(400);
    expect(redeem).not.toHaveBeenCalled();
  });

  it("stops one address after its limit and leaves the others alone", async () => {
    const post = await serve(async () => token);
    const from = (ip: string) => post({ code: CODE }, "/redeem-limited/redeem", { "cf-connecting-ip": ip });
    for (let i = 0; i < 20; i += 1) expect((await from("203.0.113.7")).status).toBe(200);
    expect((await from("203.0.113.7")).status).toBe(429);
    expect((await from("203.0.113.8")).status).toBe(200);
  });
});

describe("callerKey", () => {
  it("reads the address Cloudflare gives, not the tunnel's", () => {
    expect(callerKey({ headers: { "cf-connecting-ip": "203.0.113.7" }, ip: "172.18.0.4" })).toBe("203.0.113.7");
  });

  it("falls back to the socket's address", () => {
    expect(callerKey({ headers: {}, ip: "127.0.0.1" })).toBe("127.0.0.1");
  });

  it("counts an IPv6 network as one caller", () => {
    const key = (ip: string) => callerKey({ headers: { "cf-connecting-ip": ip }, ip: "::1" });
    expect(key("2001:db8:1:2::1")).toBe(key("2001:db8:1:2:ffff::9"));
    expect(key("2001:db8:1:2::1")).not.toBe(key("2001:db8:9:2::1"));
  });
});
