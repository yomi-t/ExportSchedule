import { ApiError } from "./errors";

/** 本体の上限(要件 14.5)。 */
export const MAX_BODY_BYTES = 32 * 1024;

/** 本体を上限つきで読み、JSON のオブジェクトとして返す。 */
export async function readJsonObject(request: Request): Promise<Record<string, unknown>> {
  const contentType = request.headers.get("Content-Type") ?? "";
  if (!contentType.toLowerCase().startsWith("application/json")) {
    throw new ApiError(422, "invalid_content_type", "Content-Type must be application/json");
  }

  // Content-Length は信用せず、実際に読んだ量で打ち切る。
  const chunks: Uint8Array[] = [];
  let size = 0;
  if (request.body) {
    for await (const chunk of request.body) {
      size += chunk.byteLength;
      if (size > MAX_BODY_BYTES) {
        throw new ApiError(413, "body_too_large", "Request body is too large");
      }
      chunks.push(chunk);
    }
  }

  let parsed: unknown;
  try {
    parsed = JSON.parse(await new Blob(chunks).text());
  } catch {
    throw new ApiError(422, "invalid_json", "Request body is not valid JSON");
  }
  if (!isObject(parsed)) {
    throw new ApiError(422, "invalid_body", "Request body must be a JSON object");
  }
  return parsed;
}

export function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
