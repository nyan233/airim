import Vue from "vue";
import Vuex from "vuex";
Vue.use(Vuex);
export const sessionKey = "airim.admin.session";
let token = "";
try {
  token = sessionStorage.getItem(sessionKey) || "";
} catch {}
export default new Vuex.Store({
  state: { token, account: null, ready: false, collapsed: false, mobileOpen: false, visited: [] },
  mutations: {
    session(state, { token = "", account = null } = {}) {
      state.token = token;
      state.account = account;
      if (!account) {
        state.visited = [];
        state.mobileOpen = false;
      }
      try {
        if (token) sessionStorage.setItem(sessionKey, token);
        else sessionStorage.removeItem(sessionKey);
      } catch {}
    },
    visit(state, route) {
      const page = route.meta;
      if (!page.id || (page.root && !state.account?.root)) return;
      const fullPath = page.group === "可观测性" ? route.fullPath : route.path;
      state.visited = [
        { id: page.id, title: page.title, fullPath },
        ...state.visited.filter((item) => item.id !== page.id),
      ];
    },
    forget(state, id) {
      state.visited = state.visited.filter((item) => item.id !== id);
    },
    mobileNav(state, open) {
      state.mobileOpen = open;
    },
    ready(state) {
      state.ready = true;
    },
    toggle(state) {
      state.collapsed = !state.collapsed;
    },
  },
});
