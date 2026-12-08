import type { AppEnv } from "./env";
import { ApiError, errorResponse } from "./shared/errors";
import { logError } from "./shared/log";
import { issueChallenge, issueToken } from "./auth/routes";

type Handler = (request: Request, env: AppEnv) => Promise<Response>;

const routes: Record<string, Partial<Record<string, Handler>>> = {
  "/v1/challenges": { POST: issueChallenge },
  "/v1/tokens": { POST: issueToken },
};

export default {
  async fetch(request, env): Promise<Response> {
    const { pathname } = new URL(request.url);
    try {
      const methods = Object.hasOwn(routes, pathname) ? routes[pathname] : undefined;
      if (!methods) throw new ApiError(404, "not_found", "Not found");
      const handler = Object.hasOwn(methods, request.method) ? methods[request.method] : undefined;
      if (!handler) throw new ApiError(405, "method_not_allowed", "Method not allowed");
      return await handler(request, env);
    } catch (error) {
      if (error instanceof ApiError) return errorResponse(error);
      // 例外の中身には入力値が含まれうるため、応答には出さない。
      logError("unhandled_error", {
        method: request.method,
        path: pathname,
        error: error instanceof Error ? error.message : String(error),
      });
      return errorResponse(new ApiError(500, "internal_error", "Internal server error"));
    }
  },
} satisfies ExportedHandler<AppEnv>;
