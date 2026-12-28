import { inject, reactive, type InjectionKey } from 'vue'
import { people, portrait } from './chat'
import type { LiveSession } from './core/session'

export const liveKey: InjectionKey<LiveSession> = Symbol('AirIM')
const demoPeople = reactive(people)

export function workspace(live = inject(liveKey, undefined)) {
  return {
    live,
    people: live?.state.people ?? demoPeople,
    portrait: live ? (id: string) => live.portrait(id) : (id: string) => demoPeople[id]?.avatar ?? portrait(id),
  }
}
