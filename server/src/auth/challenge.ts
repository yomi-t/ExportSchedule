/** App Attest に使う、1 回限りのチャレンジ。 */
import { randomToken, sha256Hex } from "../shared/crypto";
import type { AppEnv } from "../env";

export const CHALLENGE_TTL_MS = 5 * 60 * 1000;

export async function createChallenge(env: AppEnv): Promise<string> {
  const challenge = randomToken();
  const now = Date.now();
  await env.DB.batch([
    // 使われなかったチャレンジは、次の発行のときに片付ける。
    env.DB.prepare("DELETE FROM challenges WHERE expires_at <= ?").bind(now),
    env.DB.prepare("INSERT INTO challenges (challenge_hash, expires_at) VALUES (?, ?)").bind(
      await sha256Hex(challenge),
      now + CHALLENGE_TTL_MS,
    ),
  ]);
  return challenge;
}

/** 有効なチャレンジなら削除して `true` を返す。同じものは、2 度使えない。 */
export async function consumeChallenge(env: AppEnv, challenge: string): Promise<boolean> {
  const { meta } = await env.DB.prepare(
    "DELETE FROM challenges WHERE challenge_hash = ? AND expires_at > ?",
  )
    .bind(await sha256Hex(challenge), Date.now())
    .run();
  return meta.changes === 1;
}
