import {badge, button, code, createForm, el, field, heading, openDialog, pager, panel, reasonField} from "./ui.js";

export function usersView(ctx) {
  let account = "";
  async function modify(item) {
    try {
      const {user} = await ctx.api("GetUser", {user_id: item.profile.id});
      openDialog(`编辑用户 ${user.account}`, [
        field("昵称", "name", {value: user.profile.name, required: true}),
        field("禁用账号", "disabled", {type: "checkbox", value: user.disabled}),
        field("撤销现有会话", "revoke_sessions", {type: "checkbox"}),
        reasonField(),
      ], "保存", async data => {
        const change = {user_id: user.profile.id, reason: data.get("reason")};
        const name = data.get("name");
        if (name !== user.profile.name) change.name = name;
        if (data.has("disabled") !== !!user.disabled) change.disabled = data.has("disabled");
        if (data.has("revoke_sessions")) change.revoke_sessions = true;
        if (!("name" in change || "disabled" in change || change.revoke_sessions)) throw new Error("请先修改资料或选择撤销会话。");
        await ctx.api("UpdateUser", change);
        ctx.toast("用户已更新");
        listing.refresh();
      });
    } catch (error) {
      ctx.toast(error.message, true);
    }
  }
  const listing = pager({
    title: "IM 用户",
    columns: ["ID", "账号", "昵称", "状态", "操作"],
    load: async after => {
      const res = await ctx.api("ListUsers", {after_id: after, limit: 25, account});
      return {next: res.next_after_id, rows: (res.users || []).map(item => [
        code(item.profile.id), item.account, item.profile.name,
        item.disabled ? badge("已禁用", "bad") : badge("正常"), button("编辑", () => modify(item)),
      ])};
    },
  });
  const filter = createForm([field("账号", "account", {placeholder: "输入完整账号，留空查看全部"})], "查询", data => {
    account = String(data.get("account")).trim();
    return listing.refresh(true);
  }, {inline: true});
  return el("div", {}, heading("用户管理", "查询 IM 用户、调整账号状态和撤销会话。"),
    el("div", {class: "stack"}, panel("搜索", filter), listing.node));
}

export function adminsView(ctx) {
  function create() {
    openDialog("新建管理员", [
      field("账号", "account", {required: true, pattern: "[A-Za-z0-9_]{3,32}", autocomplete: "off"}),
      field("临时密码", "password", {type: "password", required: true, minlength: 12, maxlength: 72, autocomplete: "new-password"}),
    ], "创建", async data => {
      await ctx.api("CreateAccount", {account: data.get("account"), password: data.get("password")});
      ctx.toast("管理员已创建");
      listing.refresh(true);
    });
  }
  function toggle(account) {
    const disabled = !account.disabled;
    openDialog(`${disabled ? "禁用" : "恢复"}管理员 ${account.account}`, [reasonField()], "确认", async data => {
      await ctx.api("SetAccountDisabled", {account_id: account.id, disabled, reason: data.get("reason")});
      ctx.toast(disabled ? "管理员已禁用" : "管理员已恢复");
      listing.refresh();
    });
  }
  async function role(account) {
    try {
      const current = await ctx.api("GetAccountRole", {account_id: account.id});
      openDialog(`设置 ${account.account} 的角色`, [
        field("角色 ID，留空撤销授权", "role_id", {value: current.role_id || "", maxlength: 64}),
        reasonField(),
      ], "保存", async data => {
        await ctx.api("SetAccountRole", {
          account_id: account.id, role_id: String(data.get("role_id")).trim(),
          expected_version: current.version || 0, reason: data.get("reason"),
        });
        ctx.toast("角色绑定已更新");
      });
    } catch (error) {
      ctx.toast(error.message, true);
    }
  }
  const listing = pager({
    title: "管理员账号",
    actions: button("新建管理员", create, "primary"),
    columns: ["ID", "账号", "状态", "操作"],
    load: async after => {
      const res = await ctx.api("ListAccounts", {after_id: after, limit: 25});
      return {next: res.next_after_id, rows: (res.accounts || []).map(item => [
        code(item.id), item.account, item.disabled ? badge("已禁用", "bad") :
          item.must_change_password ? badge("需改密", "off") : badge("正常"),
        item.root ? badge("根管理员") : el("div", {class: "actions"},
          button("角色", () => role(item)), button(item.disabled ? "恢复" : "禁用", () => toggle(item), item.disabled ? "" : "danger")),
      ])};
    },
  });
  return el("div", {}, heading("管理员", "维护独立的管理账号与角色绑定。"), listing.node);
}

export function rolesView(ctx) {
  let deleted = false;
  function edit(role) {
    openDialog(role ? `编辑角色 ${role.role_id}` : "新建角色", [
      field("角色 ID", "role_id", {value: role?.role_id, disabled: !!role, required: true, pattern: "[a-z][a-z0-9_\\-]{0,63}"}),
      field("显示名称", "name", {value: role?.name, required: true}),
      field("权限，每行一项", "permissions", {type: "textarea", value: (role?.permissions || []).join("\n"),
        placeholder: "admin.users.read\nadmin.infra.read"}),
      reasonField(),
    ], "保存", async data => {
      await ctx.api("PutRole", {reason: data.get("reason"), role: {
        role_id: role?.role_id || data.get("role_id"), name: data.get("name"),
        expected_version: role?.version || 0,
        permissions: String(data.get("permissions")).split(/\s+/).filter(Boolean),
      }});
      ctx.toast("角色已保存");
      listing.refresh();
    });
  }
  function remove(role) {
    openDialog(`删除角色 ${role.role_id}`, [reasonField()], "确认删除", async data => {
      await ctx.api("DeleteRole", {reason: data.get("reason"), role: {role_id: role.role_id, expected_version: role.version}});
      ctx.toast("角色已删除");
      listing.refresh();
    });
  }
  const filter = field("显示已删除角色", "deleted", {type: "checkbox"});
  filter.addEventListener("change", event => {
    deleted = event.target.checked;
    listing.refresh(true);
  });
  const listing = pager({
    title: "角色列表",
    actions: el("div", {class: "actions"}, filter, ctx.account.root && button("新建角色", () => edit(), "primary")),
    columns: ["角色 ID", "名称", "权限", "版本", "操作"],
    first: "",
    load: async after => {
      const res = await ctx.api("ListRoles", {options: {after_role_id: after, limit: 25, include_deleted: deleted}});
      return {next: res.next_after_role_id, rows: (res.roles || []).map(role => [
        code(role.role_id), el("span", {}, role.name, role.deleted && "（已删除）"),
        el("span", {class: "wrap"}, (role.permissions || []).join("、") || "—"), code(role.version),
        ctx.account.root && role.role_id !== "superadmin" ? el("div", {class: "actions"},
          button(role.deleted ? "恢复" : "编辑", () => edit(role)),
          !role.builtin && !role.deleted && button("删除", () => remove(role), "danger")) : "—",
      ])};
    },
  });
  return el("div", {}, heading("角色权限", "查看角色的精确权限集合，角色修改使用版本校验。"), listing.node);
}
