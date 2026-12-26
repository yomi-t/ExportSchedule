/**
 * 構造化ログ。トークン、復旧用コード、表示名、IP アドレスは渡さない。
 */
export function logError(event: string, fields: Record<string, string | number>): void {
  console.error(JSON.stringify({ event, ...fields }));
}
