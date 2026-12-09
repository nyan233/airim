import {button, createForm, el, field, heading, panel} from "./ui.js";
import {adminsView, rolesView, usersView} from "./manage.js";
import {configView, logsView, overviewView, queuesView, servicesView} from "./ops.js";

const root = document.getElementById("app");
const storageKey = "airim.admin.session";
const pages = [
  {id: "overview", icon: "◫", title: "概览", view: overviewView},
  {id: "users", icon: "◎", title: "IM 用户", view: usersView},
  {id: "admins", icon: "♙", title: "管理员", view: adminsView, rootOnly: true},
  {id: "roles", icon: "◇", title: "角色权限", view: rolesView},
  {id: "services", icon: "▥", title: "服务节点", view: servicesView},
  {id: "queues", icon: "⇆", title: "队列与设备", view: queuesView},
  {id: "logs", icon: "☷", title: "请求日志", view: logsView},
  {id: "config", icon: "⚙", title: "服务配置", view: configView, rootOnly: true},
];

let auth = {token: "", account: null};
let toastTimer;

function getStoredToken() {
  try { return sessionStorage.getItem(storageKey) || ""; } catch { return ""; }
}

function setSession(token, account) {
  auth = {token, account};
  try {
    if (token) sessionStorage.setItem(storageKey, token);
    else sessionStorage.removeItem(storageKey);
  } catch {
    // The current page can still keep the session in memory.
  }
}

async function api(method, input = {}, anonymous = false) {
  const token = anonymous ? "" : auth.token;
  const payload = token ? {...input, session_token: token} : input;
  let response;
  try {
    response = await fetch(`/api/admin/${method}`, {
      method: "POST",
      headers: {"Content-Type": "application/json"},
      body: JSON.stringify(payload),
      cache: "no-store",
      signal: AbortSignal.timeout(15000),
    });
  } catch (error) {
    if (error.name === "TimeoutError") throw new Error("管理接口响应超时，请稍后重试。");
    throw new Error("无法连接管理网关。");
  }
  const result = await response.json().catch(() => null);
  if (!response.ok || !result) {
    const id = response.headers.get("X-Request-ID");
    throw new Error((result?.error || `管理网关返回 HTTP ${response.status}`) + (id ? `（请求 ${id}）` : ""));
  }
  const status = result.status;
  if (status && (status.code ?? 0) !== 0) {
    if (status.source === "admin" && status.code === 10001 && token && auth.token === token && method !== "ChangePassword") {
      setSession("", null);
      renderLogin("会话已失效，请重新登录。");
    }
    const error = new Error(status.message || "管理操作失败。");
    error.source = status.source;
    error.code = status.code;
    if (status.source === "permission" && status.code === 10006) error.message = "当前账号没有执行该操作的权限。";
    else error.message += `（${status.source} / ${status.code}）`;
    throw error;
  }
  return result;
}

function toast(message, failed = false) {
  const node = document.getElementById("toast");
  if (!node) return;
  clearTimeout(toastTimer);
  node.classList.toggle("error", failed);
  node.textContent = message;
  toastTimer = setTimeout(() => { node.textContent = ""; }, 5500);
}

function brand() {
  return el("a", {class: "brand", href: "#overview", "aria-label": "airim 管理台"},
    el("span", {class: "brand-mark", "aria-hidden": "true"}, "a"),
    el("span", {class: "brand-label"}, el("strong", {}, "airim"), el("small", {}, "管理台")));
}

function authShell(title, explanation, form, extra) {
  root.replaceChildren(el("main", {class: "auth"},
    el("div", {class: "auth-shell"},
      el("div", {class: "auth-brand"}, brand(), el("div", {class: "auth-wordmark", "aria-hidden": "true"}, "airim")),
      el("div", {class: "auth-form"},
        el("div", {class: "stack"}, el("h1", {}, title), explanation && el("p", {class: "muted"}, explanation)),
        extra, form))));
}

function renderLogin(message) {
  const login = createForm([
    field("管理员账号", "account", {required: true, autocomplete: "username", maxlength: 32}),
    field("密码", "password", {type: "password", required: true, autocomplete: "current-password"}),
  ], "登录", async data => {
    const session = await api("Login", {account: data.get("account"), password: data.get("password")}, true);
    if (!session.session_token || !session.account) throw new Error("管理服务未返回会话。");
    setSession(session.session_token, session.account);
    render();
  });
  authShell("管理员登录", "", login, message && el("p", {class: "notice error", role: "alert"}, message));
}

function passwordForm() {
  return createForm([
    field("当前密码", "current_password", {type: "password", required: true, autocomplete: "current-password"}),
    field("新密码", "new_password", {type: "password", required: true, minlength: 12, maxlength: 72, autocomplete: "new-password"}),
    field("确认新密码", "confirm", {type: "password", required: true, autocomplete: "new-password"}),
  ], "保存新密码", async data => {
    const password = String(data.get("new_password"));
    const size = new TextEncoder().encode(password).length;
    if (size < 12 || size > 72) throw new Error("新密码须包含 12–72 字节。");
    if (data.get("confirm") !== password) throw new Error("两次输入的新密码不一致。");
    const session = await api("ChangePassword", {current_password: data.get("current_password"), new_password: password});
    if (!session.session_token || !session.account) throw new Error("管理服务未返回新会话。");
    setSession(session.session_token, session.account);
    if (location.hash === "#password") history.replaceState(null, "", "#overview");
    render();
    toast("密码已更新");
  });
}

async function logout() {
  try {
    await api("Logout");
    setSession("", null);
    renderLogin();
  } catch (error) {
    if (auth.account?.must_change_password) {
      setSession("", null);
      renderLogin(error.message);
    } else {
      toast(error.message, true);
    }
  }
}

function render() {
  document.querySelectorAll("dialog[open]").forEach(dialog => dialog.close());
  if (!auth.account) {
    renderLogin();
    return;
  }
  if (auth.account.must_change_password) {
    authShell("设置新密码", "首次登录需改密后才能执行管理操作。", passwordForm(),
      button("退出登录", logout, "ghost"));
    return;
  }
  const available = pages.filter(page => !page.rootOnly || auth.account.root);
  const password = {id: "password", title: "修改密码", view: () => el("div", {},
    heading("修改密码", "改密后，之前签发的管理会话会失效。"), panel("管理员密码", passwordForm()))};
  const id = location.hash.slice(1);
  const selected = id === password.id ? password : available.find(page => page.id === id) || available[0];
  const nav = el("nav", {class: "nav", "aria-label": "管理导航"}, available.map(page =>
    el("a", {href: `#${page.id}`, "aria-current": page.id === selected.id ? "page" : null},
      el("span", {class: "nav-icon", "aria-hidden": "true"}, page.icon), page.title)));
  const account = auth.account;
  const identity = el("div", {class: "identity"},
    el("span", {class: "avatar", "aria-hidden": "true"}, account.account[0].toUpperCase()),
    el("strong", {class: "identity-name"}, account.account),
    el("a", {class: "button ghost", href: "#password"}, "改密"),
    button("退出", logout, "ghost"));
  root.replaceChildren(el("div", {class: "shell"},
    el("a", {class: "skip", href: "#main-content", onclick: event => {
      event.preventDefault();
      document.getElementById("main-content")?.focus();
    }}, "跳到主要内容"),
    el("aside", {class: "sidebar"}, brand(), nav),
    el("div", {class: "workspace"},
      el("header", {class: "topbar"}, el("span", {class: "topbar-name"}, "管理工作区"), identity),
      el("main", {class: "main", id: "main-content", tabindex: "-1"}, selected.view({api, toast, account}))),
    el("div", {class: "toast", id: "toast", role: "status", "aria-live": "polite"})));
  document.title = `${selected.title} · airim 管理台`;
}

window.addEventListener("hashchange", () => { if (auth.account) render(); });

auth.token = getStoredToken();
if (auth.token) {
  root.replaceChildren(el("main", {class: "auth"}, el("p", {role: "status"}, "正在验证会话…")));
  api("Me").then(result => {
    if (!result.account) throw new Error("管理服务未返回账号。");
    setSession(auth.token, result.account);
    render();
  }).catch(error => renderLogin(error.message));
} else {
  renderLogin();
}
