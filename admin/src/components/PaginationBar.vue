<script setup lang="ts">
import { computed } from 'vue'
import Icon from './Icon.vue'

const props = defineProps<{ page: number; limit: number; total: number }>()
const emit = defineEmits<{ (e: 'update:page', value: number): void }>()

const totalPages = computed(() => Math.max(1, Math.ceil(props.total / props.limit)))
const from = computed(() => (props.total === 0 ? 0 : (props.page - 1) * props.limit + 1))
const to = computed(() => Math.min(props.total, props.page * props.limit))

const pages = computed<(number | '…')[]>(() => {
  const count = totalPages.value
  const current = props.page
  if (count <= 7) return Array.from({ length: count }, (_, index) => index + 1)
  const result: (number | '…')[] = [1]
  const start = Math.max(2, current - 1)
  const end = Math.min(count - 1, current + 1)
  if (start > 2) result.push('…')
  for (let page = start; page <= end; page++) result.push(page)
  if (end < count - 1) result.push('…')
  result.push(count)
  return result
})

function go(page: number): void {
  if (page < 1 || page > totalPages.value || page === props.page) return
  emit('update:page', page)
}
</script>

<template>
  <div class="pagination">
    <div class="pagination-info">
      Showing <strong>{{ from }}–{{ to }}</strong> of <strong>{{ total }}</strong>
    </div>
    <div v-if="totalPages > 1" class="pagination-controls">
      <button
        type="button"
        class="page-btn"
        :disabled="page <= 1"
        aria-label="Previous page"
        @click="go(page - 1)"
      >
        <Icon name="chevronLeft" :size="16" />
      </button>
      <template v-for="(item, index) in pages" :key="`${item}-${index}`">
        <span v-if="item === '…'" class="page-btn" aria-hidden="true">…</span>
        <button
          v-else
          type="button"
          class="page-btn"
          :class="{ active: item === page }"
          :aria-current="item === page ? 'page' : undefined"
          @click="go(item)"
        >
          {{ item }}
        </button>
      </template>
      <button
        type="button"
        class="page-btn"
        :disabled="page >= totalPages"
        aria-label="Next page"
        @click="go(page + 1)"
      >
        <Icon name="chevronRight" :size="16" />
      </button>
    </div>
  </div>
</template>
