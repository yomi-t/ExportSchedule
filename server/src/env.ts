/** Worker のバインディング。`Env` は `wrangler types` が wrangler.jsonc から生成する。 */
export type AppEnv = Omit<Env, "APP_ATTEST_ENVIRONMENT"> & {
  APP_ATTEST_ENVIRONMENT: "development" | "production";
  /** 開発用の合言葉(secret)。development / staging でのみ使う。 */
  DEV_ATTESTATION_SECRET?: string;
};
