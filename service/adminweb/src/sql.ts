import { api } from "./api";

export function quoteIdentifier(name: string) {
  return '"' + name.replaceAll('"', '""') + '"';
}

export async function executeSQL(sql: string, reason = "") {
  const request = reason ? { sql, write: true, reason } : { sql };
  const result = await api("ExecuteSQL", request);
  if (reason ? result.rows_affected == null : !result.columns?.length)
    throw Error("管理服务未返回完整的 SQL 执行结果");
  return result;
}
