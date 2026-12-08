import { env, exports } from "cloudflare:workers";
import { describe, expect, it } from "vitest";
import { authenticate } from "../src/auth/bearer";
import { matchesETag, roomETag } from "../src/shared/etag";

describe("routing", () => {
  it.each([
    ["GET", "/v1/unknown", 404],
    ["GET", "/constructor", 404],
    ["GET", "/v1/tokens", 405],
  ])("%s %s returns %i in the error format", async (method, path, status) => {
    const response = await exports.default.fetch(`https://api.test${path}`, { method });
    expect(response.status).toBe(status);
    expect(await response.json()).toEqual({ code: expect.any(String), message: expect.any(String) });
  });
});

describe("authenticate", () => {
  it.each([undefined, "Basic abc", "Bearer ", "Bearer unknown-token"])(
    "rejects %s with 401",
    async (header) => {
      const headers: HeadersInit = header ? { Authorization: header } : {};
      await expect(
        authenticate(new Request("https://api.test/", { headers }), env),
      ).rejects.toMatchObject({ status: 401 });
    },
  );
});

describe("ETag", () => {
  const request = (value: string) =>
    new Request("https://api.test/", { headers: { "If-None-Match": value } });

  it("matches only the current revision", () => {
    expect(matchesETag(request('"r3"'), roomETag(3))).toBe(true);
    expect(matchesETag(request('W/"r3", "other"'), roomETag(3))).toBe(true);
    expect(matchesETag(request('"r2"'), roomETag(3))).toBe(false);
  });
});
