import { createHash } from "node:crypto";
import { env, exports } from "cloudflare:workers";
import { describe, expect, it } from "vitest";
import { verifyAppAttest, type AppAttestOptions } from "../src/auth/appAttest/verify";
import { APPLE_APP_ATTEST_ROOT_CA } from "../src/auth/appAttest/appleRootCa";
import { verifyAttestation } from "../src/auth/attestation";
import { decodeCbor } from "../src/auth/appAttest/cbor";
import { consumeChallenge, createChallenge } from "../src/auth/challenge";
import { sha256Hex } from "../src/shared/crypto";
import { createCredential } from "../src/auth/routes";
import fixtures from "./fixtures/app-attest.json";

const { appId, challenge, keyId, rootCertificate, attestations } = fixtures;

const options: AppAttestOptions = {
  appId,
  environment: "development",
  rootCertificate,
  now: new Date(Date.now() + 60_000),
};

const clientDataHash = (value: string) => createHash("sha256").update(value).digest();

const input = (attestationObject = attestations.development) => ({
  keyId,
  clientDataHash: clientDataHash(challenge),
  attestationObject,
});

/** テストのチャレンジは固定の値なので、発行済みとして直接登録する。 */
async function storeChallenge(expiresAt = Date.now() + 60_000): Promise<void> {
  await env.DB.prepare("INSERT OR REPLACE INTO challenges VALUES (?, ?)")
    .bind(await sha256Hex(challenge), expiresAt)
    .run();
}

describe("verifyAppAttest", () => {
  it("returns the device key for a valid attestation", () => {
    expect(verifyAppAttest(input(), options)).toEqual({ keyId, publicKey: expect.any(String) });
  });

  it("accepts a production attestation only in the production environment", () => {
    const production = { ...options, environment: "production" as const };
    expect(verifyAppAttest(input(attestations.production), production).keyId).toBe(keyId);
    expect(() => verifyAppAttest(input(attestations.production), options)).toThrow(/environment/);
    expect(() => verifyAppAttest(input(), production)).toThrow(/environment/);
  });

  it.each([
    ["another app", attestations.otherApp, /app id/],
    ["a used counter", attestations.usedCounter, /counter/],
    ["another credential id", attestations.otherCredentialId, /credential id/],
    ["no nonce", attestations.noNonce, /nonce/],
  ])("rejects %s", (_, attestationObject, reason) => {
    expect(() => verifyAppAttest(input(attestationObject), options)).toThrow(reason);
  });

  it("rejects another challenge", () => {
    expect(() => verifyAppAttest({ ...input(), clientDataHash: clientDataHash("other") }, options)).toThrow(/nonce/);
  });

  it("rejects another key id", () => {
    const other = btoa("x".repeat(32));
    expect(() => verifyAppAttest({ ...input(), keyId: other }, options)).toThrow(/key id/);
  });

  it("rejects a chain that does not lead to the Apple root", () => {
    const apple = { ...options, rootCertificate: APPLE_APP_ATTEST_ROOT_CA };
    expect(() => verifyAppAttest(input(), apple)).toThrow(/signature/);
  });

  it("rejects certificates outside their validity period", () => {
    const past = { ...options, now: new Date("2000-01-01") };
    expect(() => verifyAppAttest(input(), past)).toThrow(/validity/);
  });
});

describe("decodeCbor", () => {
  it.each([
    ["truncated bytes", [0x45, 1]],
    ["trailing data", [0x00, 0x00]],
    ["an indefinite length", [0x9f, 0xff]],
    ["deep nesting", Array(20).fill(0x81)],
  ])("rejects %s", (_, bytes) => {
    expect(() => decodeCbor(new Uint8Array(bytes))).toThrow(/CBOR/);
  });
});

describe("challenge", () => {
  it("can be used only once", async () => {
    const issued = await createChallenge(env);
    expect(await consumeChallenge(env, issued)).toBe(true);
    expect(await consumeChallenge(env, issued)).toBe(false);
  });

  it("is refused after it expires", async () => {
    await storeChallenge(Date.now() - 1);
    expect(await consumeChallenge(env, challenge)).toBe(false);
  });

  it("is issued by POST /v1/challenges", async () => {
    const response = await exports.default.fetch("https://api.test/v1/challenges", {
      method: "POST",
      headers: { "CF-Connecting-IP": "10.1.0.1" },
    });
    expect(response.status).toBe(201);
    const body = await response.json<{ challenge: string }>();
    expect(await consumeChallenge(env, body.challenge)).toBe(true);
  });
});

describe("app_attest token issuance", () => {
  const attestation = { type: "app_attest", keyId, challenge, attestationObject: attestations.development };

  it("needs an issued challenge, and uses it up", async () => {
    await expect(verifyAttestation(attestation, env, rootCertificate)).rejects.toMatchObject({
      status: 403,
    });
    await storeChallenge();
    await expect(verifyAttestation(attestation, env, rootCertificate)).resolves.toMatchObject({
      keyId,
    });
    await expect(verifyAttestation(attestation, env, rootCertificate)).rejects.toMatchObject({
      status: 403,
    });
  });

  it("reports a failed verification as 403", async () => {
    await storeChallenge();
    await expect(verifyAttestation(attestation, env)).rejects.toMatchObject({
      status: 403,
      code: "attestation_failed",
    });
  });

  it("issues only one credential per device key", async () => {
    const key = { keyId: "device-key", publicKey: "public-key" };
    const count = () => env.DB.prepare("SELECT COUNT(*) AS n FROM credentials").first<number>("n");
    await createCredential(env, key);
    const before = await count();
    await expect(createCredential(env, key)).rejects.toMatchObject({ status: 403 });
    expect(await count()).toBe(before);
  });
});
