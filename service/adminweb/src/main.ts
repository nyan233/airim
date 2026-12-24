import { createApp, h } from "vue";
import { ElConfigProvider, type ElLoading } from "element-plus";
import zhCn from "element-plus/es/locale/lang/zh-cn";
import "element-plus/es/components/base/style/css";
import "element-plus/es/components/message/style/css";
import "element-plus/es/components/message-box/style/css";
import ConsoleIcon from "./components/ConsoleIcon.vue";
import PageHeader from "./components/PageHeader.vue";
import App from "./App.vue";
import router from "./router";
import "./style.css";

const app = createApp(() => h(ElConfigProvider, { locale: zhCn }, () => h(App)));
app.use(router);
app.component("ConsoleIcon", ConsoleIcon);
app.component("PageHeader", PageHeader);
app.mount("#app");

declare module "vue" {
  interface GlobalDirectives {
    vLoading: typeof ElLoading.directive;
  }
  interface GlobalComponents {
    ConsoleIcon: typeof ConsoleIcon;
    PageHeader: typeof PageHeader;
  }
}
