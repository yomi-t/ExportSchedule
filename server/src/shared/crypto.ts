/** 秘密の値の生成と、ハッシュ化。 */

/** URL に使える、`byteLength` バイトの乱数(base64url)。 */
export function randomToken(byteLength = 32): string {
  const bytes = crypto.getRandomValues(new Uint8Array(byteLength));
  return btoa(String.fromCharCode(...bytes))
    .replaceAll("+", "-")
    .replaceAll("/", "_")
    .replaceAll("=", "");
}

// Crockford Base32。読み間違えやすい I、L、O、U を含まない。
const RECOVERY_ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ";

/** 復旧用コード。20 文字(100 ビット)を、5 文字ごとにハイフンで区切る。 */
export function randomRecoveryCode(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(20));
  // 32 は 256 を割り切るため、剰余に偏りはない。
  const chars = Array.from(bytes, (byte) => RECOVERY_ALPHABET[byte % 32]).join("");
  return chars.match(/.{5}/g)!.join("-");
}

/** UTF-8 にした文字列の SHA-256。 */
export async function sha256Bytes(value: string): Promise<Uint8Array> {
  return new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value)));
}

/** SHA-256 の 16 進文字列。トークン類は、この値だけを保存する。 */
export async function sha256Hex(value: string): Promise<string> {
  return Array.from(await sha256Bytes(value), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

/** 秘密の値の比較。ハッシュにそろえてから比べ、長さや一致位置が時間に表れないようにする。 */
export async function secretEquals(a: string, b: string): Promise<boolean> {
  const encoder = new TextEncoder();
  const [x, y] = await Promise.all(
    [a, b].map((value) => crypto.subtle.digest("SHA-256", encoder.encode(value))),
  );
  return crypto.subtle.timingSafeEqual(x, y);
}
