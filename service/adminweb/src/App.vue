<template>
  <div v-if="!ready" class="boot">
    <div v-if="sessionError" class="boot-session-error">
      <el-alert :title="sessionError" type="error" :closable="false" show-icon />
      <el-button @click="restoreSession">重新验证</el-button>
    </div>
    <template v-else><i class="el-icon-loading" /> 正在验证管理会话…</template>
  </div>
  <div v-else-if="!account || account.must_change_password" class="auth-page">
    <section class="auth-story">
      <a class="brand" href="#/overview"
        ><span class="brand-symbol">a</span> airim
        <span class="brand-caption">CONSOLE</span></a
      >
      <div class="story-copy">
        <span class="eyebrow">AIRIM / ADMINISTRATION</span>
        <h1>消息有序，<br />管理从容。</h1>
        <p>一个工作台，掌握用户、服务与消息的运行状态。</p>
        <div class="network-art" aria-hidden="true">
          <span class="orbit one"></span><span class="orbit two"></span
          ><b class="network-center">a</b
          ><i class="node n1 el-icon-chat-dot-round"></i
          ><i class="node n2 el-icon-user"></i
          ><i class="node n3 el-icon-connection"></i>
        </div>
      </div>
      <small>airim · 开源即时通讯管理平台</small>
    </section>
    <section class="auth-panel">
      <div class="auth-box">
        <span class="eyebrow">ADMIN WORKSPACE</span>
        <h2>{{ account ? "设置新密码" : "欢迎回来" }}</h2>
        <p class="subtle">
          {{
            account
              ? "首次登录，请先更新管理员密码。"
              : "登录你的 airim 管理工作台"
          }}
        </p>
        <password-form v-if="account" @done="home" /><el-form
          v-else
          label-position="top"
          @submit.native.prevent="login"
          ><el-form-item label="管理员账号"
            ><el-input
              v-model.trim="credentials.account"
              prefix-icon="el-icon-user"
              autocomplete="username"
              placeholder="输入管理员账号"
              required /></el-form-item
          ><el-form-item label="密码"
            ><el-input
              v-model="credentials.password"
              prefix-icon="el-icon-lock"
              type="password"
              show-password
              autocomplete="current-password"
              placeholder="输入密码"
              required /></el-form-item
          ><el-alert
            v-if="error"
            :title="error"
            type="error"
            :closable="false" /><el-button
            class="login-button"
            type="primary"
            native-type="submit"
            :loading="busy"
            >登录工作台 <i class="el-icon-right" /></el-button></el-form
        ><el-button v-if="account" type="text" @click="logout"
          >退出登录</el-button
        >
        <p class="auth-note">
          <i class="el-icon-lock" /> 使用独立管理员账号登录
        </p>
      </div>
    </section>
  </div>
  <div v-else class="app-wrapper" :class="{ collapsed }">
    <button
      v-if="mobileOpen"
      class="drawer-bg"
      aria-label="关闭导航"
      @click="mobileOpen = false"
    ></button>
    <aside class="sidebar-container" :class="{ 'mobile-open': mobileOpen }">
      <a class="brand" href="#/overview"
        ><span class="brand-symbol">a</span
        ><span class="brand-name">airim <small>管理控制台</small></span></a
      >

      <el-menu
        :default-active="$route.path"
        :collapse="collapsed && !mobileOpen"
        :collapse-transition="false"
        background-color="#18252f"
        text-color="#b8c4ce"
        active-text-color="#fff"
        router
        @select="mobileOpen = false"
        ><template v-for="group in groups"
          ><div v-if="!collapsed || mobileOpen" :key="group + 'label'" class="menu-group">
            {{ group }}
          </div>
          <el-menu-item
            v-for="page in available.filter((p) => p.group === group)"
            :key="page.id"
            :index="'/' + page.id"
            ><i :class="page.icon" /><span slot="title">{{
              page.title
            }}</span></el-menu-item
          ></template
        ></el-menu
      >
      <div class="sidebar-footer" v-if="!collapsed || mobileOpen">
        <span class="small-dot"></span> AirIM Administration

      </div>
    </aside>
    <div class="main-container">
      <header class="navbar">
        <button class="nav-toggle" aria-label="切换导航" @click="toggle">
          <hamburger :is-active="!collapsed" /></button
        ><el-breadcrumb separator="/"
          ><el-breadcrumb-item :to="{ path: '/overview' }"
            >管理控制台</el-breadcrumb-item
          ><el-breadcrumb-item>{{
            $route.meta.title
          }}</el-breadcrumb-item></el-breadcrumb
        >
        <div class="navbar-right">
          <span class="workspace-label">AirIM Console</span
          ><span class="nav-divider"></span
          ><el-dropdown @command="accountCommand"
            ><button class="account-button">
              <span class="avatar">{{
                account.account.slice(0, 1).toUpperCase()
              }}</span
              ><span
                >{{ account.account
                }}<small>{{
                  account.root ? "根管理员" : "管理员"
                }}</small></span
              ><i class="el-icon-arrow-down" /></button
            ><el-dropdown-menu slot="dropdown"
              ><el-dropdown-item command="password" icon="el-icon-lock"
                >修改密码</el-dropdown-item
              ><el-dropdown-item
                command="logout"
                icon="el-icon-switch-button"
                divided
                >退出登录</el-dropdown-item
              ></el-dropdown-menu
            ></el-dropdown
          >
        </div>
      </header>
      <nav class="tags-view" aria-label="已访问页面">
        <router-link
          v-for="tag in visited"
          :key="tag.id"
          :to="tag.fullPath || '/' + tag.id"
          :class="{ active: $route.meta.id === tag.id }"
          ><span v-if="$route.meta.id === tag.id" class="tag-dot"></span
          >{{ tag.title
          }}<button
            v-if="tag.id !== 'overview'"
            :aria-label="'关闭' + tag.title"
            @click.prevent="closeTag(tag)"
          >
            ×
          </button></router-link
        >
      </nav>
      <main id="main-content" class="app-main">
        <div v-if="$route.meta.root && !account.root">
          <el-empty description="此页面仅根管理员可访问" />
        </div>
        <router-view v-else :key="$route.path" />
      </main>
      <footer class="workspace-footer">
        airim 管理控制台
      </footer>
    </div>
  </div>
</template>
<script>
import { api } from "./api";
import { pages } from "./router";
import Hamburger from "./components/Hamburger.vue";
import PasswordForm from "./components/PasswordForm.vue";
export default {
  components: { Hamburger, PasswordForm },
  data: () => ({
    credentials: { account: "", password: "" },
    error: "",
    sessionError: "",
    busy: false,
    mobileOpen: false,
    visited: [pages[0]],
  }),
  computed: {
    account() {
      return this.$store.state.account;
    },
    ready() {
      return this.$store.state.ready;
    },
    collapsed() {
      return this.$store.state.collapsed;
    },
    available() {
      return pages.filter((p) => !p.hidden && (!p.root || this.account.root));
    },
    groups() {
      return [...new Set(this.available.map((p) => p.group))];
    },
  },
  watch: {
    $route: {
      immediate: true,
      handler(route) {
        document.title = `${route.meta.title || "工作台"} · airim 管理台`;
        if (route.meta.group === "可观测性") {
          const index = this.visited.findIndex((p) => p.id === route.meta.id);
          const tag = { ...route.meta, fullPath: route.fullPath };
          if (index < 0) this.visited.push(tag);
          else this.$set(this.visited, index, tag);
        } else if (route.meta.id && !this.visited.some((p) => p.id === route.meta.id))
          this.visited.push(route.meta);
      },
    },
    account(value) {
      if (!value) {
        this.visited = [pages[0]];
        this.credentials.password = "";
      }
    },
  },
  created() {
    this.restoreSession();
  },
  methods: {
    async restoreSession() {
      this.sessionError = "";
      const token = this.$store.state.token;
      if (token) {
        try {
          const r = await api("Me");
          if (!r.account) throw Error("管理服务未返回账号");
          this.$store.commit("session", { token, account: r.account });
        } catch (e) {
          if (this.$store.state.token) {
            this.sessionError = e.message;
            return;
          }
          this.error = e.message;
        }
      }
      this.$store.commit("ready");
    },
    home() {
      if (this.$route.path !== "/overview") this.$router.push("/overview");
    },
    toggle() {
      if (window.innerWidth <= 850) this.mobileOpen = !this.mobileOpen;
      else this.$store.commit("toggle");
    },
    async login() {
      if (this.busy) return;
      this.busy = true;
      this.error = "";
      try {
        const r = await api("Login", this.credentials, true);
        if (!r.session_token || !r.account) throw Error("管理服务未返回会话");
        this.$store.commit("session", {
          token: r.session_token,
          account: r.account,
        });
        this.credentials.password = "";
        if (this.$route.meta.group !== "可观测性") this.home();
      } catch (e) {
        this.error = e.message;
      } finally {
        this.busy = false;
      }
    },
    async logout() {
      try {
        await api("Logout");
        this.$store.commit("session");
      } catch (e) {
        this.$message.error(e.message);
      }
    },
    accountCommand(command) {
      if (command === "logout") this.logout();
      else if (this.$route.path !== "/password") this.$router.push("/password");
    },
    closeTag(tag) {
      this.visited = this.visited.filter((p) => p.id !== tag.id);
      if (this.$route.meta.id === tag.id) this.home();
    },
  },
};
</script>
