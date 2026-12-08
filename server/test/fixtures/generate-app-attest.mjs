// App Attest のテストデータを作り直す: `node test/fixtures/generate-app-attest.mjs`(openssl が必要)。
// 本物の Apple の証明書ではなく、同じ構造のテスト用の証明書。秘密鍵は残さない。
import { execFileSync } from "node:child_process";
import { createHash, createPublicKey } from "node:crypto";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const dir = mkdtempSync(join(tmpdir(), "app-attest-"));
const file = (name) => join(dir, name);
const openssl = (...args) => execFileSync("openssl", args, { stdio: ["ignore", "pipe", "ignore"] });
const sha256 = (data) => createHash("sha256").update(data).digest();

const APP_ID = "2KUQ5AS45S.com.taiga.ito.ExportSchedule.debug";
const CHALLENGE = "test-challenge";

for (const [name, curve] of [["root", "secp384r1"], ["intermediate", "secp384r1"], ["leaf", "prime256v1"]]) {
  openssl("ecparam", "-name", curve, "-genkey", "-noout", "-out", file(`${name}.key`));
}

function certificate(name, issuer, extensions) {
  writeFileSync(file(`${name}.ext`), extensions);
  openssl("req", "-new", "-key", file(`${name}.key`), "-subj", `/CN=Test ${name}`, "-out", file(`${name}.csr`));
  const signer = issuer
    ? ["-CA", file(`${issuer}.pem`), "-CAkey", file(`${issuer}.key`)]
    : ["-signkey", file(`${name}.key`)];
  openssl("x509", "-req", "-in", file(`${name}.csr`), ...signer, "-sha384", "-days", "36500",
    "-extfile", file(`${name}.ext`), "-out", file(`${name}.pem`));
  return readFileSync(file(`${name}.pem`), "utf8");
}

const der = (pem) => Buffer.from(pem.replace(/-----[^-]+-----|\s/g, ""), "base64");
const CA = "basicConstraints=critical,CA:TRUE\nkeyUsage=critical,keyCertSign\n";
const root = certificate("root", null, CA);
const intermediate = certificate("intermediate", "root", CA);

const publicKey = createPublicKey(readFileSync(file("leaf.key"))).export({ type: "spki", format: "der" });
const keyId = sha256(publicKey.subarray(-65));

// CBOR(長さが 65535 以下のものだけ)。
function cbor(value) {
  const head = (major, n) =>
    n < 24 ? Buffer.from([(major << 5) | n])
    : n < 256 ? Buffer.from([(major << 5) | 24, n])
    : Buffer.from([(major << 5) | 25, n >> 8, n & 255]);
  if (Buffer.isBuffer(value)) return Buffer.concat([head(2, value.length), value]);
  if (typeof value === "string") return Buffer.concat([head(3, Buffer.byteLength(value)), Buffer.from(value)]);
  if (Array.isArray(value)) return Buffer.concat([head(4, value.length), ...value.map(cbor)]);
  const entries = Object.entries(value);
  return Buffer.concat([head(5, entries.length), ...entries.flatMap(([k, v]) => [cbor(k), cbor(v)])]);
}

function attestation({ appId = APP_ID, counter = 0, aaguid = "appattestdevelop", credentialId = keyId, extension = true } = {}) {
  const counterBytes = Buffer.alloc(4);
  counterBytes.writeUInt32BE(counter);
  const authData = Buffer.concat([
    sha256(appId), Buffer.from([0x40]), counterBytes, Buffer.from(aaguid),
    Buffer.from([0, credentialId.length]), credentialId,
  ]);
  const nonce = sha256(Buffer.concat([authData, sha256(CHALLENGE)]));
  const value = `30:24:a1:22:04:20:${nonce.toString("hex").match(/../g).join(":")}`;
  const leaf = certificate("leaf", "intermediate",
    extension ? `1.2.840.113635.100.8.2=DER:${value}\n` : "basicConstraints=CA:FALSE\n");
  return cbor({
    fmt: "apple-appattest",
    attStmt: { x5c: [der(leaf), der(intermediate)], receipt: Buffer.from("test") },
    authData,
  }).toString("base64");
}

const fixtures = {
  appId: APP_ID,
  challenge: CHALLENGE,
  keyId: keyId.toString("base64"),
  rootCertificate: root,
  attestations: {
    development: attestation(),
    production: attestation({ aaguid: "appattest\0\0\0\0\0\0\0" }),
    otherApp: attestation({ appId: "AAAAAAAAAA.com.example.other" }),
    usedCounter: attestation({ counter: 1 }),
    otherCredentialId: attestation({ credentialId: sha256("other") }),
    noNonce: attestation({ extension: false }),
  },
};
writeFileSync(new URL("./app-attest.json", import.meta.url), `${JSON.stringify(fixtures, null, 2)}\n`);
rmSync(dir, { recursive: true });
