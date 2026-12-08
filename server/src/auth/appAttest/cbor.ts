/**
 * App Attest の attestation を読むための、最小限の CBOR デコーダー(RFC 8949)。
 * 整数、バイト列、文字列、配列、マップ(キーは文字列)の、長さが決まった形式だけを扱う。
 * それ以外と、壊れた入力は例外にする。
 */
export type CborValue = number | string | Uint8Array | CborValue[] | { [key: string]: CborValue };

const MAX_DEPTH = 8;

export function decodeCbor(data: Uint8Array): CborValue {
  let offset = 0;

  function take(length: number): Uint8Array {
    if (length > data.length - offset) throw new Error("CBOR: unexpected end");
    offset += length;
    return data.subarray(offset - length, offset);
  }

  function readLength(info: number): number {
    if (info < 24) return info;
    // 8 バイトの長さ(27)と、不定長(31)は使わない。
    if (info > 26) throw new Error("CBOR: unsupported length");
    return take(1 << (info - 24)).reduce((value, byte) => value * 256 + byte, 0);
  }

  function read(depth: number): CborValue {
    if (depth > MAX_DEPTH) throw new Error("CBOR: too deep");
    const [head] = take(1);
    const major = head >> 5;
    const length = readLength(head & 0x1f);
    switch (major) {
      case 0:
        return length;
      case 1:
        return -1 - length;
      case 2:
        return take(length);
      case 3:
        return new TextDecoder().decode(take(length));
      case 4: {
        const array: CborValue[] = [];
        for (let i = 0; i < length; i++) array.push(read(depth + 1));
        return array;
      }
      case 5: {
        const entries: [string, CborValue][] = [];
        for (let i = 0; i < length; i++) {
          const key = read(depth + 1);
          if (typeof key !== "string") throw new Error("CBOR: non-string key");
          entries.push([key, read(depth + 1)]);
        }
        return Object.fromEntries(entries);
      }
      default:
        throw new Error("CBOR: unsupported type");
    }
  }

  const value = read(0);
  if (offset !== data.length) throw new Error("CBOR: trailing data");
  return value;
}
