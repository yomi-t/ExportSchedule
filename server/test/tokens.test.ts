import { env, exports } from "cloudflare:workers";
import { describe, expect, it } from "vitest";
import { verifyAttestation } from "../src/auth/attestation";
import { authenticate } from "../src/auth/bearer";
import { sha256Hex } from "../src/shared/crypto";
import type { AppEnv } from "../src/env";

const dev = { type: "dev", secret: "test-only-secret" };

/** レート制限は IP ごとなので、テストごとに別の IP を使う。 */
function post(body: string, ip: string, contentType = "application/json"): Promise<Response> {
  return exports.default.fetch("https://api.test/v1/tokens", {
    method: "POST",
    headers: { "Content-Type": contentType, "CF-Connecting-IP": ip },
    body,
  });
}

function withToken(token: string): Request {
  return new Request("https://api.test/", { headers: { Authorization: `Bearer ${token}` } });
}

describe("POST /v1/tokens", () => {
  it("issues a token and a recovery code, storing only hashes", async () => {
    const response = await post(JSON.stringify({ attestation: dev }), "10.0.0.1");
    expect(response.status).toBe(201);
    expect(response.headers.get("Cache-Control")).toBe("no-store");

    const { token, recoveryCode } = await response.json<{ token: string; recoveryCode: string }>();
    expect(token).toMatch(/^[A-Za-z0-9_-]{43}$/);
    expect(recoveryCode).toMatch(/^([0-9A-HJKMNP-TV-Z]{5}-){3}[0-9A-HJKMNP-TV-Z]{5}$/);

    const row = await env.DB.prepare("SELECT * FROM credentials WHERE token_hash = ?")
      .bind(await sha256Hex(token))
      .first<Record<string, string>>();
    expect(row?.recovery_code_hash).toBe(await sha256Hex(recoveryCode));
    expect(Object.values(row ?? {})).not.toContain(token);
    expect(Object.values(row ?? {})).not.toContain(recoveryCode);

    await expect(authenticate(withToken(token), env)).resolves.toEqual({ id: row?.id });
  });

  it.each([
    ["no attestation", {}],
    ["a wrong secret", { attestation: { type: "dev", secret: "wrong" } }],
    ["an unknown type", { attestation: { type: "app_attest" } }],
  ])("rejects %s with 403", async (name, body) => {
    const response = await post(JSON.stringify(body), `10.0.1.${name.length}`);
    expect(response.status).toBe(403);
    expect(await response.json()).toMatchObject({ code: "attestation_failed" });
  });

  it("returns 429 after too many requests from one address", async () => {
    const statuses: number[] = [];
    for (let i = 0; i < 6; i++) statuses.push((await post("{}", "10.0.2.1")).status);
    expect(statuses).toEqual([403, 403, 403, 403, 403, 429]);
  });

  it.each([
    ["invalid JSON", "{", "application/json", 422],
    ["a JSON array", "[]", "application/json", 422],
    ["a non-JSON content type", "{}", "text/plain", 422],
    ["a body over 32KB", JSON.stringify({ a: "x".repeat(33 * 1024) }), "application/json", 413],
  ])("rejects %s", async (name, body, contentType, status) => {
    const response = await post(body, `10.0.3.${name.length}`, contentType);
    expect(response.status).toBe(status);
  });
});

describe("dev attestation", () => {
  it("is refused in production even with the right secret", async () => {
    const production = { ...env, ENVIRONMENT: "production" } as unknown as AppEnv;
    await expect(verifyAttestation(dev, production)).rejects.toMatchObject({ status: 403 });
  });

  it("is refused when no secret is configured", async () => {
    const unset = { ...env, DEV_ATTESTATION_SECRET: undefined } as AppEnv;
    await expect(verifyAttestation({ type: "dev", secret: "" }, unset)).rejects.toMatchObject({
      status: 403,
    });
  });
});
