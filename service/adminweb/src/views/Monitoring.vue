<template>
  <div class="boards">
    <section v-for="group in groups" :key="group.title">
      <h2>{{ group.title }}</h2>
      <div class="board-list">
        <div v-for="[id, name, details, icon] in group.items" :key="id" class="board">
          <el-icon aria-hidden="true"><component :is="icon" /></el-icon>
          <div>
            <monitor-link :board="id">{{ name }}</monitor-link>
            <p>{{ details }}</p>
          </div>
        </div>
      </div>
    </section>
  </div>
</template>
<script lang="ts">
import { Box, ChatDotSquare, Coin, Connection, FolderOpened, Guide, Iphone, Odometer, Operation, Postcard, User, UserFilled } from "@element-plus/icons-vue";
import { defineComponent } from "vue";
import MonitorLink from "../components/MonitorLink.vue";
export default defineComponent({
  components: { MonitorLink },
  setup: () => ({
    groups: [
      { title: "系统与基础设施", items: [
        ["overview", "集群总览", "采集健康、入口流量与消息积压", Odometer],
        ["containers", "容器资源", "CPU、内存、网络与磁盘读写", Box],
        ["rpc", "RPC 服务", "调用量、错误、分位耗时与运行时", Connection],
        ["gateway", "Gateway 网关", "路由流量、HTTP 状态与限流", Guide],
        ["storage", "文件存储", "上传下载、S3 回源、超时清理与通知积压", FolderOpened],
        ["mq", "MQ 队列", "投递、游标积压与阻塞分区", Operation],
        ["postgres", "PostgreSQL", "连接、事务、缓存命中与死锁", Coin],
      ] },
      { title: "即时通讯", items: [
        ["message", "消息投递", "收发、同步、推送重试与丢失", ChatDotSquare],
        ["group", "群组", "建群、成员变更与投递目标解析", UserFilled],
        ["user", "用户与会话", "注册、登录拒绝与会话签发", User],
        ["contact", "联系人", "好友申请、处理与关系查询", Postcard],
        ["mqtt", "MQTT 连接", "在线设备、认证拒绝与通知丢弃", Iphone],
      ] },
    ] as const,
  }),
});
</script>
<style scoped>
.boards h2 { font-size: 15px; margin: 0 0 14px; }
.boards section + section { margin-top: 28px; }
.board-list { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(280px, 100%), 1fr)); gap: 14px; }
.board { position: relative; display: flex; align-items: center; gap: 14px; padding: 18px; background: var(--surface); border: 1px solid var(--line); border-radius: var(--radius); }
.board > i { flex: none; width: 40px; height: 40px; color: var(--accent); background: var(--accent-soft); border-radius: 8px; font-size: 21px; }
.board:hover, .board:focus-within { border-color: var(--accent-border); background: var(--mint-tint); }
.board .el-button::after { content: ""; position: absolute; inset: 0; }
.board .el-button { position: static; padding: 3px 0; min-height: 0; font-size: 15px; font-weight: 600; }
.board p { margin: 2px 0 0; color: var(--muted); font-size: 13px; line-height: 1.5; }
</style>
