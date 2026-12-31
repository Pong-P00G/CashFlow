import { reactive } from 'vue'

export type ToastKind = 'success' | 'error' | 'info'

export interface ToastItem {
  id: number
  kind: ToastKind
  message: string
}

let nextId = 1
export const toasts = reactive<ToastItem[]>([])

function push(kind: ToastKind, message: string, timeout = 4500): void {
  const id = nextId++
  toasts.push({ id, kind, message })
  window.setTimeout(() => dismiss(id), timeout)
}

export function dismiss(id: number): void {
  const index = toasts.findIndex((toast) => toast.id === id)
  if (index !== -1) toasts.splice(index, 1)
}

export const toast = {
  success: (message: string) => push('success', message),
  error: (message: string) => push('error', message, 6500),
  info: (message: string) => push('info', message),
}
