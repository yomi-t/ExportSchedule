import { sha256Hex } from "./crypto";
import type { AppEnv } from "../env";
import { ApiError } from "./errors";

/** IP ごとのレート制限。回数は `scope` ごとに数える。超えたら 429。 */
export async function limitByIp(request: Request, env: AppEnv, scope: string): Promise<void> {
  const ip = request.headers.get("CF-Connecting-IP") ?? "unknown";
  const { success } = await env.TOKEN_RATE_LIMITER.limit({ key: `${scope}:${await sha256Hex(ip)}` });
  if (!success) throw new ApiError(429, "rate_limited", "Too many requests");
}
