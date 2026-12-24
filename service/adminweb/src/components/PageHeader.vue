<template>
  <header class="page-heading">
    <button
      class="nav-toggle"
      aria-label="切换导航"
      aria-controls="console-nav"
      :aria-expanded="state.mobileOpen"
      @click="openNav"
    >
      <hamburger :is-active="false" />
    </button>
    <h1>{{ meta.title }}</h1>
    <span v-if="meta.group === '可观测性'" class="page-caption">{{ meta.description }}</span>
    <div class="page-actions">
      <el-popover
        v-model:visible="open"
        trigger="click"
        placement="bottom-end"
        popper-class="recent-panel"
        :width="225"
        @after-enter="focusRecent"
      >
        <nav ref="pages" class="recent-pages" aria-label="已访问页面" @keydown.esc="dismiss">
          <div v-for="item in recent" :key="item.id" :class="{ current: item.id === meta.id }">
            <router-link :to="item.fullPath" @click="open = false">
              <console-icon :name="item.id" />
              {{ item.title }}
            </router-link>
            <button v-if="item.id !== 'overview'" :aria-label="'关闭' + item.title" @click="remove(item)">
              <el-icon aria-hidden="true"><Close /></el-icon>
            </button>
          </div>
        </nav>
        <template #reference>
          <button
          ref="recent"
          class="recent-toggle"
          aria-label="最近访问"
          :aria-expanded="open"
          @keydown.esc="dismiss"
        >
          <console-icon name="history" />
          <span>最近访问</span>
          <el-icon aria-hidden="true"><ArrowDown /></el-icon>
          </button>
        </template>
      </el-popover>
      <slot />
    </div>
  </header>
</template>

<script lang="ts">
import { ArrowDown, Close } from "@element-plus/icons-vue";
import { useTemplateRef, defineComponent } from "vue";
import { state, type Visit } from "../store";
import Hamburger from "./Hamburger.vue";

export default defineComponent({
  setup: () => ({
    state,
    pagesRef: useTemplateRef<HTMLElement>("pages"),
    recentRef: useTemplateRef<HTMLButtonElement>("recent"),
  }),
  components: { ArrowDown, Close, Hamburger },
  data: () => ({ open: false }),
  computed: {
    meta() {
      return this.$route.meta;
    },
    recent() {
      const { visited } = state;
      if (visited.some((p) => p.id === "overview")) return visited;
      return [...visited, { id: "overview", title: "工作台", fullPath: "/overview" }];
    },
  },
  methods: {
    openNav() {
      if (window.innerWidth <= 850) state.mobileOpen = true;
      else state.collapsed = !state.collapsed;
    },
    focusRecent() {
      if (this.open && document.activeElement === this.recentRef) {
        this.pagesRef?.querySelector("a")?.focus({ preventScroll: true });
      }
    },
    dismiss() {
      this.open = false;
      this.recentRef?.focus();
    },
    remove(item: Visit) {
      state.visited = state.visited.filter((page) => page.id !== item.id);
      if (this.meta.id === item.id) {
        this.open = false;
        this.$router.push("/overview");
      } else {
        this.recentRef?.focus();
      }
    },
  },
});
</script>
