import type { AdminRow, RoleOption } from "./types";
import { api, asError } from "./api";

export async function listAssignableRoles() {
  const roles: RoleOption[] = [];
  const cursors = new Set<string>();
  let after = "";
  do {
    if (cursors.has(after)) throw Error("角色列表分页异常，请重新加载");
    cursors.add(after);
    const result = await api("ListRoles", {
      options: { after_role_id: after, limit: 100, include_deleted: false },
    });
    for (const role of result.roles || []) {
      if (!role.role_id || role.deleted || role.role_id === "superadmin") continue;
      roles.push({ id: role.role_id, name: role.name, label: `${role.name} · ${role.role_id}` });
    }
    after = result.next_after_role_id || "";
  } while (after);
  return roles;
}

export function accountRole(id: string, roles: RoleOption[]): Partial<RoleOption> {
  return roles.find(role => role.id === id) || { id: id || "" };
}

// ListAccounts has no bindings. Share one role list across the visible page, and
// keep the account table usable while individual bindings are still loading.
export async function loadAccountRoles(rows: AdminRow[], isCurrent: () => boolean) {
  const pending = rows.filter(row => !row.root);
  let catalog: Promise<RoleOption[]> | undefined;
  async function readNext() {
    while (pending.length && isCurrent()) {
      const row = pending.shift()!;
      if (row.role) continue;
      let role;
      try {
        const { role_id: id } = await api("GetAccountRole", { account_id: row.id });
        if (!isCurrent() || row.role) continue;
        // The binding remains useful by ID even if its display name is unavailable.
        if (id && !catalog) catalog = listAssignableRoles().catch(() => []);
        role = accountRole(id, id && catalog ? await catalog : []);
      } catch (cause) {
        const e = asError(cause);
        role = { error: e.message };
      }
      // Opening or saving the editor may have supplied a newer role meanwhile.
      if (!row.role && isCurrent()) row.role = role;
    }
  }
  await Promise.all(Array.from({ length: Math.min(4, pending.length) }, readNext));
}
