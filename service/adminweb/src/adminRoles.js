import { api } from "./api";

export async function listAssignableRoles() {
  const roles = [];
  const cursors = new Set();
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
    after = result.next_after_role_id;
  } while (after);
  return roles;
}

export function accountRole(id, roles) {
  return roles.find(role => role.id === id) || { id: id || "" };
}
