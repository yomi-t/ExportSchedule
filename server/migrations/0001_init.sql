-- ユーザー(端末)ごとの資格情報。ルームをまたいで 1 つ。生の値は保存せず、ハッシュだけを持つ。
CREATE TABLE credentials (
  id TEXT PRIMARY KEY,
  token_hash TEXT NOT NULL UNIQUE,
  recovery_code_hash TEXT UNIQUE,          -- ログイン連携後は NULL
  push_token TEXT,
  user_id TEXT,                            -- 第 2 段階のログイン用
  created_at INTEGER NOT NULL
);

CREATE TABLE attested_keys (
  key_id TEXT PRIMARY KEY,
  public_key TEXT NOT NULL,
  credential_id TEXT NOT NULL REFERENCES credentials(id) ON DELETE CASCADE,
  created_at INTEGER NOT NULL
);
CREATE INDEX attested_keys_credential ON attested_keys(credential_id);

CREATE TABLE rooms (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  mode TEXT NOT NULL CHECK (mode IN ('date', 'datetime')),
  time_zone TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'polling', 'confirmed')),
  state_version INTEGER NOT NULL DEFAULT 1,
  revision INTEGER NOT NULL DEFAULT 1,
  conditions TEXT NOT NULL CHECK (json_valid(conditions)),
  conditions_version INTEGER NOT NULL DEFAULT 1,
  permissions TEXT NOT NULL CHECK (json_valid(permissions)),
  invite_token_hash TEXT NOT NULL UNIQUE,
  invite_enabled INTEGER NOT NULL DEFAULT 1 CHECK (invite_enabled IN (0, 1)),
  confirmation TEXT CHECK (confirmation IS NULL OR json_valid(confirmation)),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE participants (
  id TEXT PRIMARY KEY,
  room_id TEXT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  credential_id TEXT REFERENCES credentials(id) ON DELETE CASCADE,  -- Web の未認証参加者は NULL
  display_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('owner', 'admin', 'member')),
  auth_kind TEXT NOT NULL CHECK (auth_kind IN ('token', 'web_guest')),
  joined_at INTEGER NOT NULL
);
CREATE INDEX participants_room ON participants(room_id);
-- NULL どうしは重複とみなされないため、Web の未認証参加者は何人でも入れる。
CREATE UNIQUE INDEX participants_room_credential ON participants(room_id, credential_id);
CREATE INDEX participants_credential ON participants(credential_id);

CREATE TABLE submissions (
  participant_id TEXT PRIMARY KEY REFERENCES participants(id) ON DELETE CASCADE,
  room_id TEXT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  body TEXT NOT NULL CHECK (json_valid(body)),
  content_hash TEXT NOT NULL,
  conditions_version INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE INDEX submissions_room ON submissions(room_id);

CREATE TABLE polls (
  id TEXT PRIMARY KEY,
  room_id TEXT NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  candidates TEXT NOT NULL CHECK (json_valid(candidates)),
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
  started_by TEXT REFERENCES participants(id) ON DELETE SET NULL,
  started_at INTEGER NOT NULL,
  closed_at INTEGER
);
CREATE INDEX polls_room ON polls(room_id);
-- 開催中の投票は、ルームに 1 つだけ。
CREATE UNIQUE INDEX polls_one_open_per_room ON polls(room_id) WHERE status = 'open';

CREATE TABLE votes (
  poll_id TEXT NOT NULL REFERENCES polls(id) ON DELETE CASCADE,
  participant_id TEXT NOT NULL REFERENCES participants(id) ON DELETE CASCADE,
  candidate_key TEXT NOT NULL,
  PRIMARY KEY (poll_id, participant_id, candidate_key)
);
CREATE INDEX votes_participant ON votes(participant_id);
