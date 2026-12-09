import { verifyAppAttest, type AttestedKey } from "./appAttest/verify";
import { APPLE_APP_ATTEST_ROOT_CA } from "./appAttest/appleRootCa";
import { consumeChallenge } from "./challenge";
import { secretEquals, sha256Bytes } from "../shared/crypto";
import type { AppEnv } from "../env";
import { ApiError } from "../shared/errors";
import { isObject } from "../shared/validation";

/**
 * トークンを発行してよい相手かを確かめる(要件 6.1)。
 *
 * App Attest なら、検証した端末の鍵を返す。開発用の合言葉なら `null`。
 * どちらでもなければ 403。`rootCertificate` は、テストでだけ差し替える。
 */
export async function verifyAttestation(
  attestation: unknown,
  env: AppEnv,
  rootCertificate: string = APPLE_APP_ATTEST_ROOT_CA,
): Promise<AttestedKey | null> {
  if (!isObject(attestation)) throw attestationFailed();

  if (attestation.type === "dev" && typeof attestation.secret === "string") {
    const allowed = env.ENVIRONMENT === "development" || env.ENVIRONMENT === "staging";
    const expected: string | undefined = env.DEV_ATTESTATION_SECRET;
    if (allowed && expected && (await secretEquals(attestation.secret, expected))) return null;
  }

  const { keyId, challenge, attestationObject } = attestation;
  if (
    attestation.type === "app_attest" &&
    typeof keyId === "string" &&
    typeof challenge === "string" &&
    typeof attestationObject === "string" &&
    // 検証の成否に関係なく、チャレンジは 1 回で使い切る。
    (await consumeChallenge(env, challenge))
  ) {
    try {
      return verifyAppAttest(
        { keyId, clientDataHash: await sha256Bytes(challenge), attestationObject },
        {
          appId: env.APP_ATTEST_APP_ID,
          environment: env.APP_ATTEST_ENVIRONMENT,
          rootCertificate,
          now: new Date(),
        },
      );
    } catch {
      // 失敗の理由は、呼び出し元に教えない。
      throw attestationFailed();
    }
  }

  throw attestationFailed();
}

export function attestationFailed(): ApiError {
  return new ApiError(403, "attestation_failed", "Attestation could not be verified");
}
