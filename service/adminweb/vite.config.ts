import type { UserConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import Components from "unplugin-vue-components/vite";
import { ElementPlusResolver } from "unplugin-vue-components/resolvers";
import pkg from "./package.json" with { type: "json" };

export default {
  base: "/static/adminweb/",
  define: { __APP_VERSION__: JSON.stringify(pkg.version) },
  plugins: [
    vue(),
    Components({ dirs: [], dts: false, resolvers: [ElementPlusResolver()] }),
  ],
  // Keep lazy routes from reloading the dev server for each auto-imported style.
  optimizeDeps: {
    noDiscovery: true,
    include: [...Object.keys(pkg.dependencies), "element-plus/es"],
  },
  server: {
    port: 9527,
    proxy: {
      "/api": {
        target: process.env.ADMIN_API_URL || "http://127.0.0.1:8080",
        changeOrigin: true,
        configure(proxy) {
          proxy.on("error", (_error, _request, response) => {
            if (!("writeHead" in response) || response.headersSent) return;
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
} satisfies UserConfig;
