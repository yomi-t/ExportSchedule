import { createHash } from "node:crypto";
import { describe, expect, it } from "vitest";
import { verifyAppAttest } from "../src/auth/appAttest/verify";
import { APPLE_APP_ATTEST_ROOT_CA } from "../src/auth/appAttest/appleRootCa";
import sample from "./fixtures/apple-sample.json";

// Apple が公開している、本物の attestation のサンプル(出典は sample の source)。
// 証明書の期限は数日で切れるため、検証の時刻は、サンプルが有効だった頃に固定する。
// サンプルは、本文の手順(clientDataHash はチャレンジの SHA-256)と違い、チャレンジの文字列そのものを
// clientDataHash として渡して作られている。検証の式(nonce = SHA-256(authData || clientDataHash))は同じ。
const input = {
  keyId: sample.keyId,
  clientDataHash: new TextEncoder().encode(sample.challenge),
  attestationObject: sample.attestationObject,
};
const options = {
  appId: sample.appId,
  environment: "production" as const,
  rootCertificate: APPLE_APP_ATTEST_ROOT_CA,
  now: new Date("2026-04-21"),
};

describe("Apple's sample attestation", () => {
  it("is accepted", () => {
    expect(verifyAppAttest(input, options)).toMatchObject({ keyId: sample.keyId });
  });

  it("is refused with the hashed challenge this API uses", () => {
    const hashed = { ...input, clientDataHash: createHash("sha256").update(sample.challenge).digest() };
    expect(() => verifyAppAttest(hashed, options)).toThrow(/nonce/);
  });

  it("is refused in the development environment and for another app", () => {
    expect(() => verifyAppAttest(input, { ...options, environment: "development" })).toThrow(/environment/);
    expect(() => verifyAppAttest(input, { ...options, appId: "1234567890.com.example.other" })).toThrow(/app id/);
  });
});
