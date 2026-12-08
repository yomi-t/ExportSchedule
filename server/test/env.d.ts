declare namespace Cloudflare {
  interface Env {
    TEST_MIGRATIONS: import("cloudflare:test").D1Migration[];
    DEV_ATTESTATION_SECRET?: string;
  }
}
