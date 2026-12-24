<template>
  <nav class="side-menu" aria-label="管理导航">
    <section v-for="group in groups" :key="group.name" :aria-label="group.name">
      <button
        v-if="group.icon && !compact"
        class="menu-group"
        type="button"
        :class="{ current: current?.group === group.name }"
        :aria-current="current?.group === group.name && expanded !== group.name ? 'true' : undefined"
        :aria-expanded="expanded === group.name"
        :aria-controls="'nav-' + group.name"
        @click="expanded = expanded === group.name ? '' : group.name"
      >
        <console-icon :name="group.icon" />
        {{ group.name }}
        <el-icon class="menu-arrow" aria-hidden="true"><ArrowRight /></el-icon>
      </button>
      <div :id="'nav-' + group.name" class="menu-panel" :inert="!!group.icon && !compact && expanded !== group.name">
        <div :class="{ 'menu-children': group.icon && !compact }">
          <router-link
            v-for="page in group.items"
            :key="page.id"
            :to="'/' + page.id"
            :title="compact ? page.title : undefined"
            :aria-label="page.title"
            @click="$emit('navigate')"
          >
            <console-icon v-if="!group.icon || compact" :name="page.id" />
            <span v-if="!compact">{{ page.title }}</span>
          </router-link>
        </div>
      </div>
    </section>
  </nav>
</template>

<script lang="ts">
import { ArrowRight } from "@element-plus/icons-vue";
import { defineComponent } from "vue";
import type { RouteMeta } from "vue-router";
import { menuGroups, pages } from "../router";
import { state } from "../store";

export default defineComponent({
  components: { ArrowRight },
  emits: ["navigate"],
  data: () => ({ expanded: "" }),
  computed: {
    compact: () => state.collapsed && !state.mobileOpen,
    available: () => pages.filter(page => !page.hidden && (!page.root || state.account?.root)),
    groups() {
      return menuGroups.map(group => ({
        ...group,
        items: this.available.filter(page => page.group === group.name),
      })).filter(group => group.items.length);
    },
    current() {
      return this.available.find(page => page.id === this.$route.meta.id);
    },
  },
  watch: {
    current: {
      immediate: true,
      handler(page?: RouteMeta) {
        if (page && page.group !== "总览") this.expanded = page.group;
      },
    },
  },
});
</script>
