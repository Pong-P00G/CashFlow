<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from '../components/Icon.vue'
import PaginationBar from '../components/PaginationBar.vue'
import { api, buildQuery, errorMessage } from '../lib/api'
import {
  formatDate,
  formatDateTime,
  formatMoney,
  formatNumber,
  humanize,
  relativeTime,
} from '../lib/format'
import type {
  Account,
  Budget,
  Page,
  SavingsGoal,
  Transaction,
  UserSummary,
} from '../types'

type TabKey = 'accounts' | 'transactions' | 'budgets' | 'goals'

const route = useRoute()
const router = useRouter()
const userId = computed(() => Number(route.params.id))

const summary = ref<UserSummary | null>(null)
const summaryLoading = ref(true)
const summaryError = ref('')

const tab = ref<TabKey>('accounts')
const tabs: { key: TabKey; label: string; count: (s: UserSummary) => number }[] = [
  { key: 'accounts', label: 'Accounts', count: (s) => s.accounts },
  { key: 'transactions', label: 'Transactions', count: (s) => s.transactions },
  { key: 'budgets', label: 'Budgets', count: (s) => s.budgets },
  { key: 'goals', label: 'Savings goals', count: (s) => s.savings_goals },
]

const limit = 25
const page = ref(1)
const rows = ref<(Account | Transaction | Budget | SavingsGoal)[]>([])
const total = ref(0)
const tableLoading = ref(false)
const tableError = ref('')
const typeFilter = ref('')
let tableSeq = 0

const statusTone: Record<string, string> = {
  active: 'badge-success',
  pending: 'badge-warning',
  suspended: 'badge-danger',
  deleted: 'badge-neutral',
}

const displayName = computed(
  () => summary.value?.user.email || summary.value?.user.username || `User #${userId.value}`,
)

const initials = computed(() => displayName.value.trim().slice(0, 2).toUpperCase())

async function loadSummary(): Promise<void> {
  summaryLoading.value = true
  summaryError.value = ''
  try {
    summary.value = await api<UserSummary>(`/admin/users/${userId.value}/summary`)
  } catch (err) {
    summaryError.value = errorMessage(err)
  } finally {
    summaryLoading.value = false
  }
}

async function loadTab(): Promise<void> {
  if (!summary.value) return
  tableLoading.value = true
  tableError.value = ''
  const seq = ++tableSeq
  try {
    const query = buildQuery({
      skip: (page.value - 1) * limit,
      limit,
      transection_type: tab.value === 'transactions' && typeFilter.value ? typeFilter.value : null,
    })
    const data = await api<Page<Account | Transaction | Budget | SavingsGoal>>(
      `/admin/users/${userId.value}/${tab.value}${query}`,
    )
    if (seq !== tableSeq) return
    rows.value = data.items
    total.value = data.total
  } catch (err) {
    if (seq !== tableSeq) return
    tableError.value = errorMessage(err)
  } finally {
    if (seq === tableSeq) tableLoading.value = false
  }
}

function selectTab(key: TabKey): void {
  if (tab.value === key) return
  tab.value = key
  page.value = 1
}

onMounted(async () => {
  await loadSummary()
  await loadTab()
})

watch([tab, page, typeFilter], () => {
  void loadTab()
})

watch(userId, async () => {
  page.value = 1
  tab.value = 'accounts'
  typeFilter.value = ''
  summary.value = null
  await loadSummary()
  await loadTab()
})

const accountRows = computed(() => rows.value as Account[])
const transactionRows = computed(() => rows.value as Transaction[])
const budgetRows = computed(() => rows.value as Budget[])
const goalRows = computed(() => rows.value as SavingsGoal[])
</script>

<template>
  <div>
    <button type="button" class="back-link" @click="router.push('/users')">
      <Icon name="arrowLeft" :size="15" />
      Back to users
    </button>

    <div v-if="summaryError" class="alert alert-error" style="margin-bottom: 16px">
      <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
      <span class="grow">{{ summaryError }}</span>
      <button type="button" class="btn btn-sm btn-secondary" @click="loadSummary()">Retry</button>
    </div>

    <div v-if="summaryLoading" class="card card-pad" style="margin-bottom: 16px">
      <div class="skeleton" style="height: 58px; width: 40%; margin-bottom: 16px" />
      <div class="skeleton" style="height: 72px" />
    </div>

    <template v-else-if="summary">
      <div class="page-header">
        <div class="profile-head">
          <div class="profile-avatar">{{ initials }}</div>
          <div>
            <h1 class="page-title" style="font-size: 26px">{{ displayName }}</h1>
            <div class="flex muted" style="flex-wrap: wrap; margin-top: 6px; gap: 6px 10px">
              <span>#{{ summary.user.user_id }}</span>
              <span v-if="summary.user.username">· {{ summary.user.username }}</span>
              <span v-if="summary.user.email">· {{ summary.user.email }}</span>
              <span v-if="summary.user.phone_number">· {{ summary.user.phone_number }}</span>
            </div>
            <div class="flex" style="flex-wrap: wrap; margin-top: 10px">
              <span class="badge" :class="summary.user.role === 'admin' ? 'badge-accent' : 'badge-neutral'">
                {{ humanize(summary.user.role) }}
              </span>
              <span class="badge" :class="statusTone[summary.user.status] || 'badge-neutral'">
                {{ humanize(summary.user.status) }}
              </span>
              <span class="badge" :class="summary.user.is_active ? 'badge-success' : 'badge-danger'">
                <span class="badge-dot" />
                {{ summary.user.is_active ? 'Active' : 'Inactive' }}
              </span>
              <span class="badge" :class="summary.user.is_verified ? 'badge-success' : 'badge-neutral'">
                {{ summary.user.is_verified ? 'Verified' : 'Unverified' }}
              </span>
            </div>
          </div>
        </div>
        <div class="page-actions">
          <button type="button" class="btn btn-secondary" @click="router.push({ path: '/users', query: { edit: String(summary.user.user_id) } })">
            <Icon name="edit" :size="15" />
            Manage in users
          </button>
        </div>
      </div>

      <div class="detail-kpis" style="margin-bottom: 16px">
        <div class="detail-kpi">
          <div class="detail-kpi-value">{{ formatNumber(summary.accounts) }}</div>
          <div class="detail-kpi-label">Accounts</div>
        </div>
        <div class="detail-kpi">
          <div class="detail-kpi-value">{{ formatNumber(summary.transactions) }}</div>
          <div class="detail-kpi-label">Transactions</div>
        </div>
        <div class="detail-kpi">
          <div class="detail-kpi-value">{{ formatNumber(summary.budgets) }}</div>
          <div class="detail-kpi-label">Budgets</div>
        </div>
        <div class="detail-kpi">
          <div class="detail-kpi-value">{{ formatNumber(summary.savings_goals) }}</div>
          <div class="detail-kpi-label">Goals</div>
        </div>
        <div class="detail-kpi">
          <div class="detail-kpi-value">{{ formatNumber(summary.bills) }}</div>
          <div class="detail-kpi-label">Bills · {{ formatNumber(summary.devices) }} devices</div>
        </div>
      </div>

      <div class="card" style="margin-bottom: 16px">
        <div class="card-pad">
          <div class="kv-grid">
            <div>
              <div class="kv-label">Firebase UID</div>
              <div class="kv-value mono">{{ summary.user.firebase_uid || '—' }}</div>
            </div>
            <div>
              <div class="kv-label">Last login</div>
              <div class="kv-value" :title="formatDateTime(summary.user.last_login)">
                {{ formatDateTime(summary.user.last_login) }}
                <span v-if="summary.user.last_login" class="soft">({{ relativeTime(summary.user.last_login) }})</span>
              </div>
            </div>
            <div>
              <div class="kv-label">Joined</div>
              <div class="kv-value">{{ formatDateTime(summary.user.created_at) }}</div>
            </div>
            <div>
              <div class="kv-label">Last transaction</div>
              <div class="kv-value">{{ formatDateTime(summary.last_transaction_at) }}</div>
            </div>
            <div>
              <div class="kv-label">Last updated</div>
              <div class="kv-value">{{ formatDateTime(summary.user.updated_at) }}</div>
            </div>
            <div>
              <div class="kv-label">User ID</div>
              <div class="kv-value mono">#{{ summary.user.user_id }}</div>
            </div>
          </div>
        </div>
      </div>

      <div class="card">
        <div class="tabs" role="tablist">
          <button
            v-for="item in tabs"
            :key="item.key"
            type="button"
            role="tab"
            class="tab"
            :class="{ active: tab === item.key }"
            :aria-selected="tab === item.key"
            @click="selectTab(item.key)"
          >
            {{ item.label }}
            <span class="soft" style="margin-left: 4px">{{ formatNumber(item.count(summary)) }}</span>
          </button>
        </div>

        <div v-if="tab === 'transactions'" class="toolbar" style="border-bottom: 1px solid var(--border-soft)">
          <select v-model="typeFilter" class="select select-sm" aria-label="Filter by type">
            <option value="">All types</option>
            <option value="income">Income</option>
            <option value="expense">Expense</option>
            <option value="transfer">Transfer</option>
          </select>
          <span class="cell-sub">{{ tab === 'transactions' && typeFilter ? 'Filtered' : 'Read-only view' }}</span>
        </div>

        <div v-if="tableError" class="alert alert-error" style="margin: 16px 20px">
          <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
          <span class="grow">{{ tableError }}</span>
          <button type="button" class="btn btn-sm btn-secondary" @click="loadTab()">Retry</button>
        </div>

        <div v-else class="table-wrap">
          <!-- Accounts -->
          <table v-if="tab === 'accounts'" class="data">
            <thead>
              <tr>
                <th>Account</th>
                <th>Type</th>
                <th>Currency</th>
                <th class="cell-right">Opening balance</th>
                <th>State</th>
                <th>Created</th>
              </tr>
            </thead>
            <tbody v-if="tableLoading">
              <tr v-for="index in 4" :key="index">
                <td v-for="col in 6" :key="col"><div class="skeleton" style="height: 14px; width: 78%" /></td>
              </tr>
            </tbody>
            <tbody v-else-if="accountRows.length">
              <tr v-for="account in accountRows" :key="account.account_id">
                <td>
                  <div class="cell-strong">{{ account.account_name }}</div>
                  <div class="cell-sub">#{{ account.account_id }}</div>
                </td>
                <td><span class="badge badge-neutral">{{ humanize(account.account_type) }}</span></td>
                <td class="mono">{{ account.currency_code }}</td>
                <td class="cell-right amount-income">{{ formatMoney(account.opening_balance, account.currency_code) }}</td>
                <td>
                  <span class="badge" :class="account.is_archived ? 'badge-neutral' : 'badge-success'">
                    {{ account.is_archived ? 'Archived' : 'Open' }}
                  </span>
                </td>
                <td class="cell-muted cell-nowrap">{{ formatDate(account.created_at) }}</td>
              </tr>
            </tbody>
          </table>

          <!-- Transactions -->
          <table v-else-if="tab === 'transactions'" class="data">
            <thead>
              <tr>
                <th>Date</th>
                <th>Description</th>
                <th>Type</th>
                <th class="cell-right">Amount</th>
                <th>Account</th>
                <th>Payment</th>
                <th>Status</th>
              </tr>
            </thead>
            <tbody v-if="tableLoading">
              <tr v-for="index in 4" :key="index">
                <td v-for="col in 7" :key="col"><div class="skeleton" style="height: 14px; width: 78%" /></td>
              </tr>
            </tbody>
            <tbody v-else-if="transactionRows.length">
              <tr v-for="tx in transactionRows" :key="tx.transection_id">
                <td class="cell-muted cell-nowrap">{{ formatDate(tx.transaction_date) }}</td>
                <td>
                  <div class="cell-strong">{{ tx.description || tx.merchant_name || 'No description' }}</div>
                  <div class="cell-sub">
                    #{{ tx.transection_id }} · category {{ tx.category_id }}
                    <template v-if="tx.merchant_name && tx.description"> · {{ tx.merchant_name }}</template>
                  </div>
                </td>
                <td>
                  <span
                    class="badge"
                    :class="tx.transection_type === 'income' ? 'badge-success' : tx.transection_type === 'expense' ? 'badge-danger' : 'badge-info'"
                  >
                    {{ humanize(tx.transection_type) }}
                  </span>
                </td>
                <td
                  class="cell-right cell-nowrap"
                  :class="tx.transection_type === 'income' ? 'amount-income' : tx.transection_type === 'expense' ? 'amount-expense' : 'cell-strong'"
                >
                  {{ formatMoney(tx.amount, tx.currency_code) }}
                </td>
                <td class="mono">#{{ tx.account_id }}<template v-if="tx.destination_account_id"> → #{{ tx.destination_account_id }}</template></td>
                <td class="cell-muted">{{ humanize(tx.payment_method) }}</td>
                <td><span class="badge badge-neutral">{{ humanize(tx.status) }}</span></td>
              </tr>
            </tbody>
          </table>

          <!-- Budgets -->
          <table v-else-if="tab === 'budgets'" class="data">
            <thead>
              <tr>
                <th>Budget</th>
                <th>Period</th>
                <th class="cell-right">Amount</th>
                <th>Window</th>
                <th>Rollover</th>
              </tr>
            </thead>
            <tbody v-if="tableLoading">
              <tr v-for="index in 4" :key="index">
                <td v-for="col in 5" :key="col"><div class="skeleton" style="height: 14px; width: 78%" /></td>
              </tr>
            </tbody>
            <tbody v-else-if="budgetRows.length">
              <tr v-for="budget in budgetRows" :key="budget.budget_id">
                <td>
                  <div class="cell-strong">{{ budget.budget_name }}</div>
                  <div class="cell-sub">#{{ budget.budget_id }} · category {{ budget.category_id }}</div>
                </td>
                <td><span class="badge badge-neutral">{{ humanize(budget.budget_type) }}</span></td>
                <td class="cell-right cell-strong cell-nowrap">{{ formatMoney(budget.amount, budget.currency_code) }}</td>
                <td class="cell-muted cell-nowrap">{{ formatDate(budget.start_date) }} → {{ formatDate(budget.end_date) }}</td>
                <td>
                  <span class="badge" :class="budget.rollover_enabled ? 'badge-info' : 'badge-neutral'">
                    {{ budget.rollover_enabled ? 'On' : 'Off' }}
                  </span>
                </td>
              </tr>
            </tbody>
          </table>

          <!-- Savings goals -->
          <table v-else class="data">
            <thead>
              <tr>
                <th>Goal</th>
                <th>Status</th>
                <th class="cell-right">Current</th>
                <th class="cell-right">Target</th>
                <th>Progress</th>
                <th>Target date</th>
              </tr>
            </thead>
            <tbody v-if="tableLoading">
              <tr v-for="index in 4" :key="index">
                <td v-for="col in 6" :key="col"><div class="skeleton" style="height: 14px; width: 78%" /></td>
              </tr>
            </tbody>
            <tbody v-else-if="goalRows.length">
              <tr v-for="goal in goalRows" :key="goal.savings_goal_id">
                <td>
                  <div class="cell-strong">{{ goal.goal_name }}</div>
                  <div class="cell-sub">#{{ goal.savings_goal_id }}</div>
                </td>
                <td><span class="badge badge-neutral">{{ humanize(goal.status) }}</span></td>
                <td class="cell-right cell-strong cell-nowrap">{{ formatMoney(goal.current_amount, goal.currency_code) }}</td>
                <td class="cell-right cell-nowrap">{{ formatMoney(goal.target_amount, goal.currency_code) }}</td>
                <td style="min-width: 130px">
                  <div
                    style="height: 7px; border-radius: 999px; background: var(--surface-high); overflow: hidden"
                    :title="`${Math.min(100, Math.round((Number(goal.current_amount) / Math.max(1, Number(goal.target_amount))) * 100))}%`"
                  >
                    <div
                      style="height: 100%; border-radius: 999px; background: var(--accent)"
                      :style="{
                        width: `${Math.min(100, Math.round((Number(goal.current_amount) / Math.max(1, Number(goal.target_amount))) * 100))}%`,
                      }"
                    />
                  </div>
                </td>
                <td class="cell-muted cell-nowrap">{{ formatDate(goal.target_date) }}</td>
              </tr>
            </tbody>
          </table>
        </div>

        <div
          v-if="!tableLoading && !tableError && rows.length === 0"
          class="empty-state"
        >
          <div class="empty-state-icon"><Icon name="walletCard" :size="22" /></div>
          <div class="empty-state-title">Nothing here yet</div>
          <div>This member has no records in this section.</div>
        </div>

        <PaginationBar
          v-if="!tableLoading && total > 0"
          v-model:page="page"
          :limit="limit"
          :total="total"
        />
      </div>
    </template>
  </div>
</template>
