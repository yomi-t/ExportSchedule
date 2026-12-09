/**
 * App Attest の attestation の検証。
 * 手順は Apple の「Validating apps that connect to your server」に従う。
 */
import { Buffer } from "node:buffer";
import { createHash, X509Certificate } from "node:crypto";
import { decodeCbor, type CborValue } from "./cbor";

export type AppAttestEnvironment = "development" | "production";

export interface AppAttestInput {
  /** 端末の鍵の ID(base64)。`DCAppAttestService.generateKey` の戻り値。 */
  keyId: string;
  /** 端末が `attestKey` に渡した clientDataHash。この API では、チャレンジの UTF-8 の SHA-256。 */
  clientDataHash: Uint8Array;
  /** `attestKey` の戻り値(base64)。 */
  attestationObject: string;
}

export interface AppAttestOptions {
  /** `<Team ID>.<Bundle ID>` */
  appId: string;
  environment: AppAttestEnvironment;
  rootCertificate: string;
  now: Date;
}

export interface AttestedKey {
  keyId: string;
  /** SPKI(DER)の base64。 */
  publicKey: string;
}

const AAGUID: Record<AppAttestEnvironment, Buffer> = {
  development: Buffer.from("appattestdevelop"),
  production: Buffer.from("appattest\0\0\0\0\0\0\0"),
};

// 1.2.840.113635.100.8.2(nonce を入れる、Apple 独自の拡張)の DER。
const NONCE_EXTENSION_OID = Buffer.from("06092a864886f763640802", "hex");

/** 検証に成功したら端末の鍵を返し、失敗したら例外を投げる。 */
export function verifyAppAttest(input: AppAttestInput, options: AppAttestOptions): AttestedKey {
  const keyId = Buffer.from(input.keyId, "base64");
  const object = asMap(decodeCbor(Buffer.from(input.attestationObject, "base64")));
  check(object.fmt === "apple-appattest", "format");
  const authData = Buffer.from(asBytes(object.authData));
  const chain = asMap(object.attStmt).x5c;
  check(Array.isArray(chain) && chain.length === 2, "chain length");

  // 証明書の連なり: leaf ← intermediate ← Apple のルート。
  const [leaf, intermediate] = chain.map((der) => new X509Certificate(asBytes(der)));
  const root = new X509Certificate(options.rootCertificate);
  checkIssuedBy(intermediate, root, options.now);
  checkIssuedBy(leaf, intermediate, options.now);
  check(intermediate.ca, "intermediate is not a CA");

  // leaf に埋め込まれた nonce が、この authData と clientDataHash から作られたものか。
  const nonce = sha256(Buffer.concat([authData, input.clientDataHash]));
  check(nonceExtension(leaf.raw).equals(nonce), "nonce");

  // 鍵の ID は、公開鍵(非圧縮の点、65 バイト)のハッシュ。
  const { publicKey } = leaf;
  check(publicKey.asymmetricKeyDetails?.namedCurve === "prime256v1", "key type");
  const spki = publicKey.export({ type: "spki", format: "der" });
  check(sha256(spki.subarray(-65)).equals(keyId), "key id");

  // authData: RP ID のハッシュ(32)、フラグ(1)、カウンター(4)、AAGUID(16)、ID の長さ(2)、ID。
  check(authData.length >= 55, "authenticator data");
  check(authData.subarray(0, 32).equals(sha256(options.appId)), "app id");
  check(authData.readUInt32BE(33) === 0, "counter");
  check(authData.subarray(37, 53).equals(AAGUID[options.environment]), "environment");
  const credentialIdEnd = 55 + authData.readUInt16BE(53);
  check(authData.subarray(55, credentialIdEnd).equals(keyId), "credential id");

  return { keyId: keyId.toString("base64"), publicKey: spki.toString("base64") };
}

function sha256(data: string | Uint8Array): Buffer {
  return createHash("sha256").update(data).digest();
}

function check(condition: unknown, reason: string): asserts condition {
  if (!condition) throw new Error(`App Attest: ${reason}`);
}

function asBytes(value: CborValue | undefined): Uint8Array {
  check(value instanceof Uint8Array, "expected bytes");
  return value;
}

function asMap(value: CborValue | undefined): Record<string, CborValue> {
  check(
    typeof value === "object" && !Array.isArray(value) && !(value instanceof Uint8Array),
    "expected map",
  );
  return value;
}

function checkIssuedBy(certificate: X509Certificate, issuer: X509Certificate, now: Date): void {
  check(certificate.checkIssued(issuer) && certificate.verify(issuer.publicKey), "signature");
  check(
    new Date(certificate.validFrom) <= now && now <= new Date(certificate.validTo),
    "certificate validity",
  );
}

/** DER の要素を 1 つ読む。 */
function derElement(data: Buffer, offset: number) {
  const tag = data[offset];
  let length = data[offset + 1];
  let start = offset + 2;
  if (length >= 0x80) {
    const size = length & 0x7f;
    check(size >= 1 && size <= 3, "DER length");
    length = data.readUIntBE(start, size);
    start += size;
  }
  const end = start + length;
  check(end <= data.length, "DER bounds");
  return { tag, value: data.subarray(start, end), raw: data.subarray(offset, end), end };
}

function derChildren(data: Buffer) {
  const children: ReturnType<typeof derElement>[] = [];
  for (let offset = 0; offset < data.length; offset = children.at(-1)!.end) {
    children.push(derElement(data, offset));
  }
  return children;
}

/**
 * 証明書の拡張から nonce を取り出す。
 * 値は `SEQUENCE { [1] { OCTET STRING (32 バイト) } }`。
 */
function nonceExtension(certificate: Uint8Array): Buffer {
  const tbs = derElement(derElement(Buffer.from(certificate), 0).value, 0).value;
  const wrapper = derChildren(tbs).find((element) => element.tag === 0xa3);
  check(wrapper, "extensions");
  for (const extension of derChildren(derElement(wrapper.value, 0).value)) {
    const fields = derChildren(extension.value);
    if (!fields[0].raw.equals(NONCE_EXTENSION_OID)) continue;
    const sequence = derElement(fields.at(-1)!.value, 0);
    return derElement(derElement(sequence.value, 0).value, 0).value;
  }
  throw new Error("App Attest: nonce extension is missing");
}
