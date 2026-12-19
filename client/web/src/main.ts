import { createApp } from 'vue'
import App from './App.vue'
import './style.css'

if (import.meta.env.MODE === 'offline' || new URLSearchParams(location.search).get('demo') === '1') {
  createApp(App).mount('#app')
} else {
  import('./Login.vue').then(({ default: Login }) => createApp(Login).mount('#app'))
}
