<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'
import Icon from '../components/Icon.vue'
import PaginationBar from '../components/PaginationBar.vue'
import { api, buildQuery, errorMessage } from '../lib/api'
import { formatDate, formatDateTime, formatMoney, formatNumber, humanize } from '../lib/format'
import type { Account, Budget, Page, SavingsGoal, Transaction } from '../types'

type ResourceKey = 'accounts' | 'transactions' | 'budgets' | 'goals'
type Row = Account | Transaction | Budget | SavingsGoal

const route = useRoute()
const definitions: Record<ResourceKey, {
  title: string
  description: string
  icon: string
  searchHint: string
  filters: { key: string; label: string; options: { value: string; label: string }[] }[]
  defaultSort: string
  columns: { key: string; label: string; sort?: string }[]
}> = {
  accounts: {
    title: 'Accounts', description: 'Review member accounts and their balances across CashFlow.',
    icon: 'wallet', searchHint: 'Search account, member email or username…', defaultSort: 'created_at',
    filters: [
      { key: 'account_type', label: 'All account types', options: ['cash', 'bank', 'credit_card', 'wallet', 'other'].map((value) => ({ value, label: humanize(value) })) },
      { key: 'is_archived', label: 'Open & archived', options: [{ value: 'false', label: 'Open' }, { value: 'true', label: 'Archived' }] },
    ],
    columns: [
      { key: 'account_name', label: 'Account', sort: 'account_name' }, { key: 'owner', label: 'Owner' },
      { key: 'account_type', label: 'Type' }, { key: 'currency_code', label: 'Currency' },
      { key: 'opening_balance', label: 'Opening balance', sort: 'opening_balance' },
      { key: 'is_archived', label: 'State' }, { key: 'created_at', label: 'Created', sort: 'created_at' },
    ],
  },
  transactions: {
    title: 'Transactions', description: 'Inspect posted member activity and transaction status.',
    icon: 'receipt', searchHint: 'Search description, merchant or member…', defaultSort: 'transaction_date',
    filters: [
      { key: 'transection_type', label: 'All types', options: ['income', 'expense', 'transfer'].map((value) => ({ value, label: humanize(value) })) },
      { key: 'status', label: 'All statuses', options: ['posted', 'pending', 'failed'].map((value) => ({ value, label: humanize(value) })) },
    ],
    columns: [
      { key: 'transaction_date', label: 'Date', sort: 'transaction_date' }, { key: 'description', label: 'Description' },
      { key: 'owner', label: 'Owner' }, { key: 'transection_type', label: 'Type' },
      { key: 'amount', label: 'Amount', sort: 'amount' }, { key: 'status', label: 'Status' },
    ],
  },
  budgets: {
    title: 'Budgets', description: 'Review member budgets, periods, and spending limits.',
    icon: 'target', searchHint: 'Search budget or member…', defaultSort: 'start_date',
    filters: [{ key: 'budget_type', label: 'All periods', options: ['daily', 'weekly', 'monthly', 'yearly'].map((value) => ({ value, label: humanize(value) })) }],
    columns: [
      { key: 'budget_name', label: 'Budget', sort: 'budget_name' }, { key: 'owner', label: 'Owner' },
      { key: 'budget_type', label: 'Period' }, { key: 'amount', label: 'Amount', sort: 'amount' },
      { key: 'window', label: 'Window' }, { key: 'rollover_enabled', label: 'Rollover' },
    ],
  },
  goals: {
    title: 'Savings goals', description: 'Track member goals, progress, and target dates.',
    icon: 'target', searchHint: 'Search goal or member…', defaultSort: 'target_date',
    filters: [{ key: 'status', label: 'All statuses', options: ['active', 'completed', 'paused', 'cancelled'].map((value) => ({ value, label: humanize(value) })) }],
    columns: [
      { key: 'goal_name', label: 'Goal', sort: 'goal_name' }, { key: 'owner', label: 'Owner' },
      { key: 'status', label: 'Status' }, { key: 'progress', label: 'Progress' },
      { key: 'target_date', label: 'Target date', sort: 'target_date' },
    ],
  },
}

const resource = computed(() => (route.meta.resource as ResourceKey) || 'accounts')
const definition = computed(() => definitions[resource.value])
const search = ref('')
const appliedSearch = ref('')
const ownerId = ref('')
const filterValues = ref<Record<string, string>>({})
const page = ref(1)
const limit = 25
const sort = ref('')
const order = ref<'asc' | 'desc'>('desc')
const loading = ref(true)
const error = ref('')
const rows = ref<Row[]>([])
const total = ref(0)
let searchTimer = 0
let requestSeq = 0

const hasFilters = computed(() => Boolean(appliedSearch.value || ownerId.value || Object.values(filterValues.value).some(Boolean)))

function getQueryFilter(key: string): string | null {
  return filterValues.value[key] || null
}

async function load(): Promise<void> {
  loading.value = true
  error.value = ''
  const seq = ++requestSeq
  const filters: Record<string, string | number | null> = {
    search: appliedSearch.value || null,
    user_id: ownerId.value ? Number(ownerId.value) : null,
    skip: (page.value - 1) * limit,
    limit,
    sort: sort.value || definition.value.defaultSort,
    order: order.value,
  }
  for (const filter of definition.value.filters) filters[filter.key] = getQueryFilter(filter.key)
  try {
    const data = await api<Page<Row>>(`/admin/${resource.value}${buildQuery(filters)}`)
    if (seq !== requestSeq) return
    rows.value = data.items
    total.value = data.total
  } catch (err) {
    if (seq !== requestSeq) return
    error.value = errorMessage(err)
  } finally {
    if (seq === requestSeq) loading.value = false
  }
}

function updateSort(key?: string): void {
  if (!key) return
  if (sort.value === key) order.value = order.value === 'asc' ? 'desc' : 'asc'
  else {
    sort.value = key
    order.value = key === 'account_name' || key === 'budget_name' || key === 'goal_name' ? 'asc' : 'desc'
  }
  page.value = 1
  void load()
}

function clearFilters(): void {
  search.value = ''
  appliedSearch.value = ''
  ownerId.value = ''
  filterValues.value = {}
  page.value = 1
}

function ownerName(row: Row): string {
  const owner = row.owner
  return owner?.email || owner?.username || `User #${row.user_id}`
}

function rowValue(row: Row, key: string): string {
  const value = row as unknown as Record<string, unknown>
  if (key === 'account_type' || key === 'transection_type' || key === 'budget_type' || key === 'status') return humanize(String(value[key] ?? ''))
  if (key === 'opening_balance') return formatMoney(String(value.opening_balance ?? '0'), String(value.currency_code ?? ''))
  if (key === 'amount') return formatMoney(String(value.amount ?? '0'), String(value.currency_code ?? ''))
  if (key === 'transaction_date' || key === 'target_date' || key === 'created_at') return formatDateTime(String(value[key] ?? ''))
  if (key === 'is_archived') return value.is_archived ? 'Archived' : 'Open'
  if (key === 'rollover_enabled') return value.rollover_enabled ? 'On' : 'Off'
  if (key === 'description') return String(value.description || value.merchant_name || 'No description')
  if (key === 'window') return `${formatDate(String(value.start_date))} → ${formatDate(String(value.end_date))}`
  return String(value[key] ?? '—')
}

function progress(row: SavingsGoal): number {
  const target = Number(row.target_amount)
  if (!target) return 0
  return Math.min(100, Math.round((Number(row.current_amount) / target) * 100))
}

function rowId(row: Row): number {
  const idKey = resource.value === 'accounts'
    ? 'account_id'
    : resource.value === 'transactions'
      ? 'transection_id'
      : resource.value === 'budgets'
        ? 'budget_id'
        : 'savings_goal_id'
  return Number((row as unknown as Record<string, unknown>)[idKey])
}

watch(search, (value) => {
  window.clearTimeout(searchTimer)
  searchTimer = window.setTimeout(() => {
    appliedSearch.value = value.trim()
  }, 300)
})
watch([appliedSearch, ownerId, filterValues, page], () => {
  if (page.value !== 1 && (appliedSearch.value || ownerId.value || Object.values(filterValues.value).some(Boolean))) page.value = 1
  else void load()
}, { deep: true })
watch(resource, () => {
  search.value = ''
  appliedSearch.value = ''
  ownerId.value = ''
  filterValues.value = {}
  page.value = 1
  sort.value = ''
  order.value = 'desc'
  void load()
})
onMounted(() => void load())
onBeforeUnmount(() => window.clearTimeout(searchTimer))
</script>

<template>
  <div class="space-y-4">
    <div class="page-header mb-6 flex flex-wrap items-end justify-between gap-4">
      <div>
        <h1 class="page-title">{{ definition.title }}</h1>
        <p class="page-subtitle">{{ definition.description }}</p>
      </div>
      <div class="page-actions">
        <button type="button" class="btn btn-secondary admin-action" :disabled="loading" @click="load()">
          <Icon name="refresh" :size="15" /> Refresh
        </button>
      </div>
    </div>

    <div class="card admin-card">
      <div class="toolbar management-toolbar">
        <div class="input-icon-wrap">
          <Icon name="search" :size="16" />
          <input v-model="search" type="search" class="input" :placeholder="definition.searchHint" :aria-label="`Search ${definition.title.toLowerCase()}`" />
        </div>
        <input v-model="ownerId" type="number" min="1" class="input input-sm owner-filter" placeholder="Owner user ID" aria-label="Filter by owner user ID" />
        <select
          v-for="filter in definition.filters"
          :key="filter.key"
          v-model="filterValues[filter.key]"
          class="select select-sm"
          :aria-label="filter.label"
        >
          <option value="">{{ filter.label }}</option>
          <option v-for="option in filter.options" :key="option.value" :value="option.value">{{ option.label }}</option>
        </select>
        <input v-model="filterValues.currency_code" class="input input-sm currency-filter" maxlength="3" placeholder="Currency" aria-label="Filter by currency code" />
        <button v-if="hasFilters" type="button" class="btn btn-ghost btn-sm" @click="clearFilters">
          <Icon name="close" :size="15" /> Clear
        </button>
        <span class="grow" />
        <span class="cell-sub">{{ formatNumber(total) }} records</span>
      </div>

      <div v-if="error" class="alert alert-error" style="margin: 16px 20px">
        <Icon name="alert" :size="17" />
        <span class="grow">{{ error }}</span>
        <button type="button" class="btn btn-sm btn-secondary" @click="load()">Retry</button>
      </div>

      <div class="table-wrap">
        <table class="data">
          <thead><tr>
            <th v-for="column in definition.columns" :key="column.key">
              <button v-if="column.sort" type="button" class="th-sort" @click="updateSort(column.sort)">
                {{ column.label }}
                <span v-if="sort === column.sort || (!sort && definition.defaultSort === column.sort)" class="sort-mark">{{ order === 'asc' ? '▲' : '▼' }}</span>
              </button>
              <span v-else>{{ column.label }}</span>
            </th>
            <th>Inspect</th>
          </tr></thead>
          <tbody v-if="loading">
            <tr v-for="index in 5" :key="index"><td v-for="column in definition.columns.length + 1" :key="column"><div class="skeleton" style="height: 14px; width: 76%" /></td></tr>
          </tbody>
          <tbody v-else-if="rows.length">
            <tr v-for="row in rows" :key="rowId(row)">
              <td v-for="column in definition.columns" :key="column.key" :class="{ 'cell-nowrap': ['opening_balance', 'amount', 'transaction_date', 'target_date'].includes(column.key) }">
                <template v-if="column.key === 'owner'">
                  <span class="cell-strong">{{ ownerName(row) }}</span>
                  <div class="cell-sub">#{{ row.user_id }}</div>
                </template>
                <template v-else-if="column.key === 'progress' && resource === 'goals'">
                  <div class="progress-cell">
                    <div class="progress-track"><div class="progress-fill" :style="{ width: `${progress(row as SavingsGoal)}%` }" /></div>
                    <span>{{ progress(row as SavingsGoal) }}%</span>
                    <div class="cell-sub">{{ formatMoney((row as SavingsGoal).current_amount, (row as SavingsGoal).currency_code) }} of {{ formatMoney((row as SavingsGoal).target_amount, (row as SavingsGoal).currency_code) }}</div>
                  </div>
                </template>
                <template v-else-if="column.key === 'account_name' || column.key === 'description' || column.key === 'budget_name' || column.key === 'goal_name'">
                  <span class="cell-strong">{{ rowValue(row, column.key) }}</span>
                  <div class="cell-sub">#{{ rowId(row) }}</div>
                </template>
                <template v-else-if="column.key === 'is_archived' || column.key === 'rollover_enabled' || column.key === 'status'">
                  <span class="badge" :class="rowValue(row, column.key) === 'Archived' || rowValue(row, column.key) === 'Failed' || rowValue(row, column.key) === 'Cancelled' ? 'badge-danger' : 'badge-neutral'">{{ rowValue(row, column.key) }}</span>
                </template>
                <span v-else :class="{ mono: column.key === 'currency_code', 'cell-muted': column.key === 'created_at' }">{{ rowValue(row, column.key) }}</span>
              </td>
              <td>
                <RouterLink :to="`/users/${row.user_id}`" class="btn-icon" :aria-label="`Inspect owner ${ownerName(row)}`" title="Inspect owner">
                  <Icon name="eye" :size="16" />
                </RouterLink>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div v-if="!loading && !error && !rows.length" class="empty-state">
        <div class="empty-state-icon"><Icon :name="definition.icon" :size="22" /></div>
        <div class="empty-state-title">{{ hasFilters ? 'No matching records' : `No ${definition.title.toLowerCase()} yet` }}</div>
        <div>{{ hasFilters ? 'Try changing or clearing the filters.' : 'Records will appear here as members use CashFlow.' }}</div>
      </div>
      <PaginationBar v-if="!loading && total > 0" v-model:page="page" :limit="limit" :total="total" />
    </div>
  </div>
</template>

<style scoped>
.th-sort { background: none; border: 0; padding: 0; color: inherit; font: inherit; letter-spacing: inherit; text-transform: inherit; display: inline-flex; align-items: center; gap: 4px; cursor: pointer; }
.th-sort:hover { color: var(--ink); }
.sort-mark { font-size: 9px; color: var(--accent); }
.progress-cell { min-width: 130px; display: grid; grid-template-columns: minmax(52px, 1fr) auto; align-items: center; gap: 5px 8px; }
.progress-track { height: 7px; border-radius: 999px; background: var(--surface-high); overflow: hidden; }
.progress-fill { height: 100%; border-radius: inherit; background: var(--accent); }
.progress-cell .cell-sub { grid-column: 1 / -1; }
@media (max-width: 620px) { .owner-filter { width: 120px; } .currency-filter { width: 92px; } }
</style>
