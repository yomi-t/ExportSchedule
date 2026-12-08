/** ルームの `revision` から作る ETag(要件 14.1)。 */
export function roomETag(revision: number): string {
  return `"r${revision}"`;
}

/** `If-None-Match` が一致するなら、304 を返してよい。 */
export function matchesETag(request: Request, etag: string): boolean {
  const header = request.headers.get("If-None-Match");
  if (!header) return false;
  return header
    .split(",")
    .map((value) => value.trim().replace(/^W\//, ""))
    .includes(etag);
}
