<template>
  <header class="page-heading">
    <button
      class="nav-toggle"
      aria-label="切换导航"
      aria-controls="console-nav"
      :aria-expanded="String($store.state.mobileOpen)"
      @click="openNav"
    >
      <hamburger :is-active="false" />
    </button>
    <h1>{{ meta.title }}</h1>
    <span v-if="meta.group === '可观测性'" class="page-caption">{{ meta.description }}</span>
    <div class="page-actions">
      <el-popover
        v-model="open"
        trigger="click"
        placement="bottom-end"
        popper-class="recent-panel"
        :width="225"
        @after-enter="focusRecent"
      >
        <nav ref="pages" class="recent-pages" aria-label="已访问页面" @keydown.esc="dismiss">
          <div v-for="item in recent" :key="item.id" :class="{ current: item.id === meta.id }">
            <router-link :to="item.fullPath" @click.native="open = false">
              <console-icon :name="item.id" />
              {{ item.title }}
            </router-link>
            <button v-if="item.id !== 'overview'" :aria-label="'关闭' + item.title" @click="remove(item)">
              <i class="el-icon-close" />
            </button>
          </div>
        </nav>
        <button
          slot="reference"
          ref="recent"
          class="recent-toggle"
          aria-label="最近访问"
          :aria-expanded="String(open)"
          @keydown.esc="dismiss"
        >
          <console-icon name="history" />
          <span>最近访问</span>
          <i class="el-icon-arrow-down" />
        </button>
      </el-popover>
      <slot />
    </div>
  </header>
</template>

<script>
import Hamburger from "./Hamburger.vue";

export default {
  components: { Hamburger },
  data: () => ({ open: false }),
  computed: {
    meta() {
      return this.$route.meta;
    },
    recent() {
      const { visited } = this.$store.state;
      if (visited.some((p) => p.id === "overview")) return visited;
      return [...visited, { id: "overview", title: "工作台", fullPath: "/overview" }];
    },
  },
  methods: {
    openNav() {
      if (window.innerWidth <= 850) this.$store.commit("mobileNav", true);
      else this.$store.commit("toggle");
    },
    focusRecent() {
      if (this.open && document.activeElement === this.$refs.recent) {
        this.$refs.pages.querySelector("a")?.focus({ preventScroll: true });
      }
    },
    dismiss() {
      this.open = false;
      this.$refs.recent.focus();
    },
    remove(item) {
      this.$store.commit("forget", item.id);
      if (this.meta.id === item.id) {
        this.open = false;
        this.$router.push("/overview");
      } else {
        this.$refs.recent.focus();
      }
    },
  },
};
</script>
