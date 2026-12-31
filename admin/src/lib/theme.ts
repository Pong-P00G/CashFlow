import { computed, reactive } from 'vue'

export type ThemeMode = 'light' | 'dark'

const STORAGE_KEY = 'cashflow-admin-theme'

function initialTheme(): ThemeMode {
  try {
    const stored = window.localStorage.getItem(STORAGE_KEY)
    if (stored === 'light' || stored === 'dark') return stored
  } catch {
    // localStorage can be unavailable in private modes.
  }
  return window.matchMedia?.('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'
}

const state = reactive<{ mode: ThemeMode }>({ mode: initialTheme() })

function apply(): void {
  document.documentElement.setAttribute('data-theme', state.mode)
}

apply()

function toggle(): void {
  state.mode = state.mode === 'dark' ? 'light' : 'dark'
  apply()
  try {
    window.localStorage.setItem(STORAGE_KEY, state.mode)
  } catch {
    // ignore storage errors
  }
}

export function useTheme() {
  return {
    isDark: computed(() => state.mode === 'dark'),
    toggle,
  }
}
