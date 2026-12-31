<script setup lang="ts">
import { dismiss, toasts } from '../lib/toast'
import Icon from './Icon.vue'

function iconFor(kind: string): string {
  if (kind === 'success') return 'check'
  if (kind === 'error') return 'alert'
  return 'shield'
}
</script>

<template>
  <div class="toast-host" aria-live="polite">
    <div v-for="item in toasts" :key="item.id" class="toast" :class="`toast-${item.kind}`">
      <span class="toast-icon"><Icon :name="iconFor(item.kind)" :size="17" /></span>
      <span class="toast-message">{{ item.message }}</span>
      <button type="button" class="toast-close" aria-label="Dismiss" @click="dismiss(item.id)">
        <Icon name="close" :size="15" />
      </button>
    </div>
  </div>
</template>
