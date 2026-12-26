-- App Attest の 1 回限りのチャレンジ。生の値は保存せず、ハッシュだけを持つ。
CREATE TABLE challenges (
  challenge_hash TEXT PRIMARY KEY,
  expires_at INTEGER NOT NULL
);
CREATE INDEX challenges_expires ON challenges(expires_at);
