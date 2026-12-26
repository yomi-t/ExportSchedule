import type { AppEnv } from "../env";
import { randomRecoveryCode, randomToken, sha256Hex } from "../shared/crypto";
import { limitByIp } from "../shared/rateLimit";
import { readJsonObject } from "../shared/validation";
import type { AttestedKey } from "./appAttest/verify";
import { attestationFailed, verifyAttestation } from "./attestation";
import { createChallenge } from "./challenge";

/** `POST /v1/challenges` — App Attest の前に、1 回限りのチャレンジを受け取る。 */
export async function issueChallenge(request: Request, env: AppEnv): Promise<Response> {
  await limitByIp(request, env, "challenges");
  return Response.json(
    { challenge: await createChallenge(env) },
    { status: 201, headers: { "Cache-Control": "no-store" } },
  );
}

/** `POST /v1/tokens` — トークンと復旧用コードを発行する。どちらも、返すのはこの 1 回だけ。 */
export async function issueToken(request: Request, env: AppEnv): Promise<Response> {
  // 検証より先に制限して、失敗する試行も数える。
  await limitByIp(request, env, "tokens");

  const body = await readJsonObject(request);
  const attestedKey = await verifyAttestation(body.attestation, env);

  return Response.json(await createCredential(env, attestedKey), {
    status: 201,
    headers: { "Cache-Control": "no-store" },
  });
}

/** 資格情報を保存する。App Attest の鍵は、1 つにつき 1 回だけ使える。 */
export async function createCredential(env: AppEnv, attestedKey: AttestedKey | null) {
  const id = crypto.randomUUID();
  const token = randomToken();
  const recoveryCode = randomRecoveryCode();
  const now = Date.now();

  const statements = [
    env.DB.prepare(
      "INSERT INTO credentials (id, token_hash, recovery_code_hash, created_at) VALUES (?, ?, ?, ?)",
    ).bind(id, await sha256Hex(token), await sha256Hex(recoveryCode), now),
  ];
  if (attestedKey) {
    statements.push(
      env.DB.prepare(
        "INSERT INTO attested_keys (key_id, public_key, credential_id, created_at) VALUES (?, ?, ?, ?)",
      ).bind(attestedKey.keyId, attestedKey.publicKey, id, now),
    );
  }

  try {
    await env.DB.batch(statements);
  } catch (error) {
    if (error instanceof Error && error.message.includes("attested_keys.key_id")) {
      throw attestationFailed();
    }
    throw error;
  }
  return { token, recoveryCode };
}
