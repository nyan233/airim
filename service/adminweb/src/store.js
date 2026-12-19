import Vue from "vue";
import Vuex from "vuex";
Vue.use(Vuex);
export const sessionKey = "airim.admin.session";
let token = "";
try {
  token = sessionStorage.getItem(sessionKey) || "";
} catch {}
export default new Vuex.Store({
  state: { token, account: null, ready: false, collapsed: false },
  mutations: {
    session(state, { token = "", account = null } = {}) {
      state.token = token;
      state.account = account;
      try {
        if (token) sessionStorage.setItem(sessionKey, token);
        else sessionStorage.removeItem(sessionKey);
      } catch {}
    },
    ready(state) {
      state.ready = true;
    },
    toggle(state) {
      state.collapsed = !state.collapsed;
    },
  },
});
