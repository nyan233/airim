<template>
  <div v-if="!ready" class="boot">
    <div v-if="sessionError" class="boot-session-error">
      <el-alert :title="sessionError" type="error" :closable="false" show-icon />
      <el-button @click="restoreSession">重新验证</el-button>
    </div>
    <template v-else>
      <el-icon class="is-loading" aria-hidden="true"><Loading /></el-icon>
      正在验证管理会话…
    </template>
  </div>
  <main v-else-if="!account || account.must_change_password" class="auth-page">
    <section class="auth-box">
      <a class="brand" href="#/overview">
        <img :src="logo" alt="" />
        airim
      </a>
      <h1>{{ account ? "设置新密码" : "欢迎回来" }}</h1>
      <p class="auth-intro">
        {{ account ? "首次登录，请先更新管理员密码。" : "使用管理员账号登录管理控制台" }}
      </p>
      <password-form v-if="account" @done="home" />
      <el-form v-else label-position="top" @submit.prevent="login">
        <el-form-item label="管理员账号" for="admin-account">
          <el-input
            id="admin-account"
            v-model.trim="credentials.account"
            :prefix-icon="User"
            autocomplete="username"
            placeholder="输入管理员账号"
            required
          />
        </el-form-item>
        <el-form-item label="密码" for="admin-password">
          <el-input
            id="admin-password"
            v-model="credentials.password"
            :prefix-icon="Lock"
            type="password"
            show-password
            autocomplete="current-password"
            placeholder="输入密码"
            required
          />
        </el-form-item>
        <el-alert v-if="error" :title="error" type="error" :closable="false" />
        <el-button class="login-button" type="primary" native-type="submit" :loading="busy">
          登录工作台
          <el-icon aria-hidden="true"><Right /></el-icon>
        </el-button>
      </el-form>
      <el-button v-if="account" link type="primary" @click="logout">退出登录</el-button>
    </section>
  </main>
  <div v-else class="app-wrapper" :class="{ collapsed }" @keydown.esc="closeNav">
    <button v-if="mobileOpen" class="drawer-bg" aria-label="关闭导航" @click="closeNav"></button>
    <aside id="console-nav" class="sidebar-container" :class="{ 'mobile-open': mobileOpen }">
      <div class="sidebar-brand">
        <router-link class="brand" to="/overview" aria-label="airim 工作台" @click="closeNav">
          <img :src="logo" alt="" />
          <span>airim</span>
        </router-link>
        <button ref="collapse" class="collapse-button" aria-label="收起导航" @click="toggle">
          <console-icon name="sidebar" />
        </button>
      </div>
      <nav class="side-menu" aria-label="管理导航">
        <section v-for="group in groups" :key="group" :aria-label="group">
          <div v-if="group !== '总览'" class="menu-group">{{ group }}</div>
          <router-link
            v-for="page in available.filter((p) => p.group === group)"
            :key="page.id"
            :to="'/' + page.id"
            :class="{ active: page.id === $route.meta.id }"
            :title="collapsed ? page.title : undefined"
            :aria-label="page.title"
            @click="closeNav"
          >
            <console-icon :name="page.id" />
            <span>{{ page.title }}</span>
          </router-link>
        </section>
      </nav>
      <el-dropdown class="sidebar-account" placement="top-start" trigger="click" @command="accountCommand">
        <button class="account-button" :aria-label="account.account + ' 账号菜单'">
          <span class="avatar">{{ account.account.slice(0, 1).toUpperCase() }}</span>
          <span class="account-info">
            {{ account.account }}
            <small>{{ account.root ? "根管理员" : "管理员" }}</small>
          </span>
          <el-icon aria-hidden="true"><ArrowUp /></el-icon>
        </button>
        <template #dropdown>
          <el-dropdown-menu>
          <el-dropdown-item command="password" :icon="Lock">修改密码</el-dropdown-item>
          <el-dropdown-item command="logout" :icon="SwitchButton" divided>退出登录</el-dropdown-item>
          </el-dropdown-menu>
        </template>
      </el-dropdown>
    </aside>
    <div class="main-container" :inert="mobileOpen">
      <main id="main-content" class="app-main">
        <template v-if="$route.meta.root && !account.root">
          <page-header />
          <el-empty description="此页面仅根管理员可访问" />
        </template>
        <router-view v-else :key="$route.path" />
      </main>
    </div>
  </div>
</template>
<script lang="ts">
import type { Account } from "./types";
import type { RouteLocationNormalizedLoaded } from "vue-router";
import { ArrowUp, Loading, Lock, Right, SwitchButton, User } from "@element-plus/icons-vue";
import { ElMessage } from "element-plus";
import { useTemplateRef, defineComponent } from "vue";
import { state, setSession, visit } from "./store";
import { api, asError } from "./api";
import { pages } from "./router";
import logo from "./console.svg?inline";
import PasswordForm from "./components/PasswordForm.vue";
export default defineComponent({
  setup: () => ({
    Lock, SwitchButton, User,
    collapseRef: useTemplateRef<HTMLButtonElement>("collapse"),
  }),
  components: { ArrowUp, Loading, Right, PasswordForm },
  data: () => ({
    mobile: window.matchMedia("(max-width: 850px)"),
    credentials: { account: "", password: "" },
    error: "",
    sessionError: "",
    busy: false,
    logo,
  }),
  computed: {
    mobileOpen() {
      return state.mobileOpen;
    },
    account() {
      return state.account;
    },
    ready() {
      return state.ready;
    },
    collapsed() {
      return state.collapsed;
    },
    available() {
      return pages.filter((p) => !p.hidden && (!p.root || this.account?.root));
    },
    groups() {
      return [...new Set(this.available.map((p) => p.group))];
    },
  },
  watch: {
    $route: {
      immediate: true,
      handler(route: RouteLocationNormalizedLoaded) {
        document.title = `${route.meta.title || "工作台"} · airim 管理台`;
        if (this.account) visit(route);
        this.closeNav();
      },
    },
    account(value: Account | null) {
      if (!value) this.credentials.password = "";
      else visit(this.$route);
    },
    collapsed(value: boolean) {
      this.$nextTick(() => {
        const button = value ? document.querySelector<HTMLElement>(".nav-toggle") : this.collapseRef;
        button?.focus({ preventScroll: true });
      });
    },
    mobileOpen(open: boolean) {
      if (open) this.$nextTick(() => this.collapseRef?.focus());
    },
  },
  created() {
    this.restoreSession();
  },
  mounted() {
    this.mobile.addEventListener("change", this.closeNav);
  },
  beforeUnmount() {
    this.mobile.removeEventListener("change", this.closeNav);
  },
  methods: {
    closeNav() {
      if (!this.mobileOpen) return;
      state.mobileOpen = false;
      this.$nextTick(() => document.querySelector<HTMLElement>(".nav-toggle")?.focus({ preventScroll: true }));
    },
    async restoreSession() {
      this.sessionError = "";
      const token = state.token;
      if (token) {
        try {
          const r = await api("Me");
          if (!r.account) throw Error("管理服务未返回账号");
          setSession({ token, account: r.account });
        } catch (cause) {
          const e = asError(cause);
          if (state.token) {
            this.sessionError = e.message;
            return;
          }
          this.error = e.message;
        }
      }
      state.ready = true;
    },
    home() {
      if (this.$route.path !== "/overview") this.$router.push("/overview");
    },
    toggle() {
      if (this.mobileOpen) this.closeNav();
      else state.collapsed = !state.collapsed;
    },
    async login() {
      if (this.busy) return;
      this.busy = true;
      this.error = "";
      try {
        const r = await api("Login", this.credentials, true);
        if (!r.session_token || !r.account) throw Error("管理服务未返回会话");
        setSession({
          token: r.session_token,
          account: r.account,
        });
        this.credentials.password = "";
        if (this.$route.meta.group !== "可观测性") this.home();
      } catch (cause) {
        const e = asError(cause);
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
    async logout() {
      try {
        await api("Logout");
        setSession();
      } catch (cause) {
        const e = asError(cause);
        ElMessage.error(e.message);
      }
    },
    accountCommand(command: string) {
      this.closeNav();
      if (command === "logout") this.logout();
      else if (this.$route.path !== "/password") this.$router.push("/password");
    },
  },
});
</script>
