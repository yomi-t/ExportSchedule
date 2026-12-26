import { env } from "cloudflare:workers";
import { describe, expect, it } from "vitest";

function insertRoom(id: string) {
  return env.DB.prepare(
    `INSERT INTO rooms (id, name, mode, time_zone, conditions, permissions, invite_token_hash, created_at, updated_at)
     VALUES (?1, 'room', 'date', 'Asia/Tokyo', '{}', '{}', ?1, 0, 0)`,
  ).bind(id);
}

function insertParticipant(id: string, roomId: string, credentialId: string | null) {
  return env.DB.prepare(
    `INSERT INTO participants (id, room_id, credential_id, display_name, role, auth_kind, joined_at)
     VALUES (?, ?, ?, 'name', 'member', 'token', 0)`,
  ).bind(id, roomId, credentialId);
}

async function count(table: string, roomId: string): Promise<number | null> {
  return env.DB.prepare(`SELECT COUNT(*) AS n FROM ${table} WHERE room_id = ?`)
    .bind(roomId)
    .first<number>("n");
}

describe("schema", () => {
  it("allows one participant per credential in a room", async () => {
    await env.DB.prepare(
      "INSERT INTO credentials (id, token_hash, created_at) VALUES ('c1', 'h1', 0)",
    ).run();
    await insertRoom("unique").run();
    await insertParticipant("p1", "unique", "c1").run();
    await expect(insertParticipant("p2", "unique", "c1").run()).rejects.toThrow(/UNIQUE/);
  });

  it("allows one open poll per room", async () => {
    await insertRoom("polls").run();
    const insert = (id: string) =>
      env.DB.prepare(
        "INSERT INTO polls (id, room_id, candidates, started_at) VALUES (?, 'polls', '[]', 0)",
      ).bind(id);
    await insert("poll1").run();
    await expect(insert("poll2").run()).rejects.toThrow(/UNIQUE/);
  });

  it("deletes participants together with the room", async () => {
    await insertRoom("cascade").run();
    await insertParticipant("p3", "cascade", null).run();
    await env.DB.prepare("DELETE FROM rooms WHERE id = 'cascade'").run();
    expect(await count("participants", "cascade")).toBe(0);
  });
});

// QA C7-01。確定などの複数の書き込みは、batch がまとめて取り消されることを前提にする。
describe("D1 batch", () => {
  it("rolls back every statement when one fails", async () => {
    await insertRoom("batch").run();
    await expect(
      env.DB.batch([
        insertParticipant("p4", "batch", null),
        insertParticipant("p4", "batch", null),
      ]),
    ).rejects.toThrow(/UNIQUE/);
    expect(await count("participants", "batch")).toBe(0);
  });
});
