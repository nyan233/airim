import { api } from "./api";

export type EditorMode = "create" | "edit" | "run" | "archive" | "view";
export const states: Record<string, [string, "info" | "primary" | "success" | "danger" | "warning"]> = {
  PENDING: ["等待派发", "info"],
  RUNNING: ["执行中", "primary"],
  SUCCEEDED: ["成功", "success"],
  FAILED: ["失败", "danger"],
  TIMED_OUT: ["超时", "danger"],
  UNKNOWN: ["待核对", "warning"],
  SKIPPED: ["已跳过", "info"],
};

export const manage = (action: string, fields: object = {}) =>
  api("ManageCronJobs", { request: { ...fields, action } });

export function localTime(ms?: number, zone?: string) {
  if (!ms) return "—";
  const at = new Date(Number(ms));
  try {
    return at.toLocaleString("sv-SE", { timeZone: zone || undefined });
  } catch {
    // The service may have a newer IANA database than the browser.
    return at.toISOString();
  }
}

export function operationID() {
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  return Array.from(bytes, (n) => n.toString(16).padStart(2, "0")).join("");
}
