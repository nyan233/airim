import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue2";
export default defineConfig({
  base: "/static/adminweb/",
  resolve: {
    alias: [{ find: /^vue$/, replacement: "vue/dist/vue.runtime.common.js" }],
    dedupe: ["vue"],
  },
  plugins: [vue()],
  build: {
    // Preserve Element UI's legacy reactive-store initialization. Production
    // browser tests cover table rendering; Rollup tree-shaking loses updates.
    rollupOptions: { treeshake: false },
    outDir: "dist",
    emptyOutDir: false,
    assetsDir: "assets",
  },
  server: {
    port: 9527,
    proxy: {
      "/api": {
        target: process.env.ADMIN_API_URL || "http://127.0.0.1:8080",
        changeOrigin: true,
        configure(proxy) {
          proxy.on("error", (_error, _request, response) => {
            if (!response.writeHead || response.headersSent) return;
            response.writeHead(502, {
              "Content-Type": "application/json; charset=utf-8",
            });
            response.end(
              JSON.stringify({
                error:
                  "无法连接业务网关，请启动后端或配置 ADMIN_API_URL 后重启前端开发服务器。",
              }),
            );
          });
        },
      },
    },
  },
});
