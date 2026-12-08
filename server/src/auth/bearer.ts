import { sha256Hex } from "../shared/crypto";
import type { AppEnv } from "../env";
import { ApiError } from "../shared/errors";

export interface Credential {
  id: string;
}

/** `Authorization: Bearer` のトークンから、資格情報を返す。不正なら 401。 */
export async function authenticate(request: Request, env: AppEnv): Promise<Credential> {
  const match = /^Bearer ([A-Za-z0-9_-]{1,128})$/.exec(request.headers.get("Authorization") ?? "");
  if (!match) throw unauthorized();

  const credential = await env.DB.prepare("SELECT id FROM credentials WHERE token_hash = ?")
    .bind(await sha256Hex(match[1]))
    .first<Credential>();
  if (!credential) throw unauthorized();
  return credential;
}

function unauthorized(): ApiError {
  return new ApiError(401, "unauthorized", "A valid token is required");
}
