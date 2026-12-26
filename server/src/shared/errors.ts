/** API のエラー(要件 14.3)。 */
export type ErrorStatus = 400 | 401 | 403 | 404 | 405 | 409 | 413 | 422 | 429 | 500;

export class ApiError extends Error {
  constructor(
    readonly status: ErrorStatus,
    readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

export function errorResponse(error: ApiError): Response {
  const headers = new Headers({ "Cache-Control": "no-store" });
  if (error.status === 429) headers.set("Retry-After", "60");
  return Response.json({ code: error.code, message: error.message }, { status: error.status, headers });
}
