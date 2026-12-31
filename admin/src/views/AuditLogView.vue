<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import Icon from '../components/Icon.vue'
import PaginationBar from '../components/PaginationBar.vue'
import { api, buildQuery, errorMessage } from '../lib/api'
import { formatDateTime, humanize } from '../lib/format'
import type { AuditLog, Page } from '../types'

const limit = 25
const page = ref(1)
const searchInput = ref('')
const appliedSearch = ref('')
const actionFilter = ref('')
const entityFilter = ref('')
const fromDate = ref('')
const toDate = ref('')

const loading = ref(true)
const error = ref('')
const logs = ref<AuditLog[]>([])
const total = ref(0)
const expanded = ref<Set<number>>(new Set())
let requestSeq = 0
let searchTimer: number | undefined

// Server-side exact match on `action` and `entity_type`; suggestions are offered
// as free text with a datalist so new action names keep working without a redeploy.
const knownActions = [
  'user.create',
  'user.update',
  'user.delete',
  'currency.create',
  'currency.update',
  'currency.delete',
]
const knownEntities = ['user', 'currency']

const hasFilters = computed(
  () =>
    Boolean(
      appliedSearch.value ||
        actionFilter.value.trim() ||
        entityFilter.value.trim() ||
        fromDate.value ||
        toDate.value,
    ),
)

function toIsoStart(value: string): string | null {
  if (!value) return null
  const date = new Date(`${value}T00:00:00`)
  return Number.isNaN(date.getTime()) ? null : date.toISOString()
}

function toIsoEnd(value: string): string | null {
  if (!value) return null
  const date = new Date(`${value}T23:59:59.999`)
  return Number.isNaN(date.getTime()) ? null : date.toISOString()
}

async function load(): Promise<void> {
  loading.value = true
  error.value = ''
  const seq = ++requestSeq
  try {
    const query = buildQuery({
      search: appliedSearch.value || null,
      action: actionFilter.value.trim() || null,
      entity_type: entityFilter.value.trim() || null,
      from: toIsoStart(fromDate.value),
      to: toIsoEnd(toDate.value),
      skip: (page.value - 1) * limit,
      limit,
    })
    const data = await api<Page<AuditLog>>(`/admin/audit-logs${query}`)
    if (seq !== requestSeq) return
    logs.value = data.items
    total.value = data.total
  } catch (err) {
    if (seq !== requestSeq) return
    error.value = errorMessage(err)
  } finally {
    if (seq === requestSeq) loading.value = false
  }
}

watch(searchInput, (value) => {
  window.clearTimeout(searchTimer)
  searchTimer = window.setTimeout(() => {
    appliedSearch.value = value.trim()
    page.value = 1
  }, 320)
})

watch([appliedSearch, actionFilter, entityFilter, fromDate, toDate], () => {
  if (page.value !== 1) page.value = 1
  else void load()
})

watch(page, () => void load())

onMounted(() => void load())
onBeforeUnmount(() => window.clearTimeout(searchTimer))

function clearFilters(): void {
  searchInput.value = ''
  appliedSearch.value = ''
  actionFilter.value = ''
  entityFilter.value = ''
  fromDate.value = ''
  toDate.value = ''
  page.value = 1
}

function toggleExpanded(logId: number): void {
  const next = new Set(expanded.value)
  if (next.has(logId)) next.delete(logId)
  else next.add(logId)
  expanded.value = next
}

function actionTone(action: string): string {
  if (action.endsWith('.delete')) return 'badge-danger'
  if (action.endsWith('.create')) return 'badge-success'
  if (action.endsWith('.update')) return 'badge-info'
  return 'badge-neutral'
}

function prettyChanges(log: AuditLog): string {
  const value = log.changes
  if (value === null || value === undefined) return 'No change details recorded.'
  try {
    return JSON.stringify(value, null, 2)
  } catch {
    return String(value)
  }
}
</script>

<template>
  <div>
    <div class="page-header">
      <div>
        <h1 class="page-title">Audit log</h1>
        <p class="page-subtitle">
          A chronological record of administrative actions — who changed what, and when.
        </p>
      </div>
      <div class="page-actions">
        <button type="button" class="btn btn-secondary" :disabled="loading" @click="load()">
          <Icon name="refresh" :size="15" />
          Refresh
        </button>
      </div>
    </div>

    <div class="card">
      <div class="toolbar">
        <div class="input-icon-wrap">
          <Icon name="search" :size="16" />
          <input
            v-model="searchInput"
            type="search"
            class="input"
            placeholder="Search summary or actor email…"
            aria-label="Search audit log"
          />
        </div>
        <input
          v-model="actionFilter"
          type="text"
          class="input input-sm"
          list="audit-actions"
          placeholder="Action (e.g. user.update)"
          aria-label="Filter by action"
          style="width: 190px"
        />
        <datalist id="audit-actions">
          <option v-for="action in knownActions" :key="action" :value="action" />
        </datalist>
        <input
          v-model="entityFilter"
          type="text"
          class="input input-sm"
          list="audit-entities"
          placeholder="Entity (user, currency)"
          aria-label="Filter by entity"
          style="width: 160px"
        />
        <datalist id="audit-entities">
          <option v-for="entity in knownEntities" :key="entity" :value="entity" />
        </datalist>
        <label class="flex soft" style="font-size: 12px; gap: 6px">
          From
          <input v-model="fromDate" type="date" class="input input-sm" aria-label="From date" style="width: 140px" />
        </label>
        <label class="flex soft" style="font-size: 12px; gap: 6px">
          To
          <input v-model="toDate" type="date" class="input input-sm" aria-label="To date" style="width: 140px" />
        </label>
        <button v-if="hasFilters" type="button" class="btn btn-ghost btn-sm" @click="clearFilters">
          <Icon name="close" :size="15" />
          Clear
        </button>
        <span class="grow" />
        <span class="cell-sub">{{ total }} entries</span>
      </div>

      <div v-if="error" class="alert alert-error" style="margin: 16px 20px">
        <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
        <span class="grow">{{ error }}</span>
        <button type="button" class="btn btn-sm btn-secondary" @click="load()">Retry</button>
      </div>

      <div v-if="loading" class="loading-block">
        <span class="spinner" />
        Loading audit entries…
      </div>

      <div v-else-if="!error && !logs.length" class="empty-state">
        <div class="empty-state-icon"><Icon name="audit" :size="22" /></div>
        <div class="empty-state-title">{{ hasFilters ? 'No matching entries' : 'No audit entries yet' }}</div>
        <div>{{ hasFilters ? 'Try widening the filters.' : 'Admin actions will appear here as they happen.' }}</div>
      </div>

      <div v-else-if="logs.length" class="audit-list">
        <article v-for="log in logs" :key="log.log_id" class="audit-row">
          <div class="audit-main">
            <div class="audit-top">
              <span class="badge" :class="actionTone(log.action)">{{ log.action }}</span>
              <span class="badge badge-neutral">
                {{ humanize(log.entity_type) }}
                <template v-if="log.entity_id"> #{{ log.entity_id }}</template>
              </span>
              <span class="audit-summary">{{ log.summary }}</span>
            </div>
            <div class="audit-meta">
              <span>
                <Icon name="user" :size="13" />
                <template v-if="log.actor_user_id">
                  <RouterLink :to="`/users/${log.actor_user_id}`">
                    {{ log.actor_email || `User #${log.actor_user_id}` }}
                  </RouterLink>
                </template>
                <template v-else>{{ log.actor_email || 'System' }}</template>
              </span>
              <span v-if="log.ip_address">
                <Icon name="shield" :size="13" />
                {{ log.ip_address }}
              </span>
              <span :title="log.created_at">
                <Icon name="calendar" :size="13" />
                {{ formatDateTime(log.created_at) }}
              </span>
              <span class="soft">#{{ log.log_id }}</span>
            </div>
          </div>
          <div class="audit-actions">
            <button
              v-if="log.changes"
              type="button"
              class="btn btn-ghost btn-sm"
              :aria-expanded="expanded.has(log.log_id)"
              @click="toggleExpanded(log.log_id)"
            >
              <Icon :name="expanded.has(log.log_id) ? 'chevronLeft' : 'chevronRight'" :size="14" />
              {{ expanded.has(log.log_id) ? 'Hide details' : 'Details' }}
            </button>
          </div>
          <pre v-if="expanded.has(log.log_id)" class="json-block audit-json">{{ prettyChanges(log) }}</pre>
        </article>
      </div>

      <PaginationBar v-if="!loading && total > 0" v-model:page="page" :limit="limit" :total="total" />
    </div>
  </div>
</template>

<style scoped>
.audit-list {
  display: flex;
  flex-direction: column;
}

.audit-row {
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto;
  gap: 4px 14px;
  padding: 14px 20px;
  border-bottom: 1px solid var(--border-soft);
}

.audit-row:last-child {
  border-bottom: none;
}

.audit-main {
  min-width: 0;
}

.audit-top {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}

.audit-summary {
  font-weight: 600;
  font-size: 13.5px;
  word-break: break-word;
}

.audit-meta {
  display: flex;
  align-items: center;
  gap: 6px 16px;
  flex-wrap: wrap;
  margin-top: 8px;
  font-size: 12.5px;
  color: var(--ink-muted);
}

.audit-meta span {
  display: inline-flex;
  align-items: center;
  gap: 5px;
}

.audit-json {
  grid-column: 1 / -1;
  margin-top: 10px;
}

@media (max-width: 620px) {
  .audit-row {
    grid-template-columns: minmax(0, 1fr);
  }
  .audit-actions {
    justify-self: start;
  }
}
</style>
