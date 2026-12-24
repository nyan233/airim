import { reactive } from "vue";
import type { RouteLocationNormalizedLoaded } from "vue-router";
import type { Account } from "./types";

export interface Visit { id: string; title: string; fullPath: string }
interface Session { token: string; account: Account }

const sessionKey = "airim.admin.session";
let token = "";
try {
  token = sessionStorage.getItem(sessionKey) || "";
} catch {}

export const state = reactive({
  token,
  account: null as Account | null,
  ready: false,
  collapsed: false,
  mobileOpen: false,
  visited: [] as Visit[],
});

export function setSession(session?: Session) {
  state.token = session?.token ?? "";
  state.account = session?.account ?? null;
  if (!session) {
    state.visited = [];
    state.mobileOpen = false;
  }
  try {
    if (state.token) sessionStorage.setItem(sessionKey, state.token);
    else sessionStorage.removeItem(sessionKey);
  } catch {}
}

export function visit(route: RouteLocationNormalizedLoaded) {
  const page = route.meta;
  if (!page.id || (page.root && !state.account?.root)) return;
  const fullPath = page.group === "可观测性" ? route.fullPath : route.path;
  state.visited = [
    { id: page.id, title: page.title, fullPath },
    ...state.visited.filter((item) => item.id !== page.id),
  ];
}
