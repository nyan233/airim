import Vue from "vue";
import Vuex from "vuex";
Vue.use(Vuex);
const key = "airim.admin.session";
let token = "";
try {
  token = sessionStorage.getItem(key) || "";
} catch {}
export default new Vuex.Store({
  state: { token, account: null, ready: false, collapsed: false },
  mutations: {
    session(state, { token = "", account = null } = {}) {
      state.token = token;
      state.account = account;
      try {
        if (token) sessionStorage.setItem(key, token);
        else sessionStorage.removeItem(key);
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
