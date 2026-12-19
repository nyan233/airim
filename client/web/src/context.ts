import { inject, type InjectionKey } from 'vue'
import { people, portrait } from './chat'
import type { LiveSession } from './core/session'

export const liveKey: InjectionKey<LiveSession> = Symbol('AirIM')

export function workspace(live = inject(liveKey, undefined)) {
  return {
    live,
    people: live?.state.people ?? people,
    portrait: live ? (id: string) => live.portrait(id) : portrait,
  }
}
