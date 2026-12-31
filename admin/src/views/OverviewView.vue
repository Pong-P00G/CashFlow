<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import type { EChartsCoreOption } from 'echarts/core'
import EChart from '../components/EChart.vue'
import Icon from '../components/Icon.vue'
import { api, errorMessage } from '../lib/api'
import { formatNumber, humanize } from '../lib/format'
import { useTheme } from '../lib/theme'
import type { StatsOverview } from '../types'

const { isDark } = useTheme()

const ranges = [7, 30, 90]
const days = ref(30)
const loading = ref(true)
const refreshing = ref(false)
const error = ref('')
const stats = ref<StatsOverview | null>(null)

const palette = ['#3D744C', '#9B8B4D', '#527C68', '#8C674B', '#6C7F58', '#718A7A']

const muted = computed(() => (isDark.value ? '#BDC9B8' : '#566957'))
const faint = computed(() => (isDark.value ? '#91A18F' : '#788879'))
const splitLine = computed(() => (isDark.value ? '#27372A' : '#E7ECDF'))
const tooltipStyle = computed(() => ({
  backgroundColor: isDark.value ? '#233328' : '#203326',
  borderWidth: 0,
  textStyle: { color: '#F3F4E8', fontSize: 12 },
}))

async function load(initial = false): Promise<void> {
  if (initial) loading.value = true
  else refreshing.value = true
  error.value = ''
  try {
    stats.value = await api<StatsOverview>(`/admin/stats/overview?days=${days.value}`)
  } catch (err) {
    error.value = errorMessage(err)
  } finally {
    loading.value = false
    refreshing.value = false
  }
}

onMounted(() => load(true))
watch(days, () => load())

const dates = computed(() => (stats.value?.signups ?? []).map((item) => item.date.slice(5)))

const signupsOption = computed<EChartsCoreOption>(() => ({
  grid: { left: 12, right: 16, top: 24, bottom: 8, containLabel: true },
  tooltip: { trigger: 'axis', ...tooltipStyle.value },
  xAxis: {
    type: 'category',
    data: dates.value,
    boundaryGap: false,
    axisTick: { show: false },
    axisLine: { lineStyle: { color: splitLine.value } },
    axisLabel: { color: faint.value, fontSize: 11 },
  },
  yAxis: {
    type: 'value',
    minInterval: 1,
    splitLine: { lineStyle: { color: splitLine.value } },
    axisLabel: { color: faint.value, fontSize: 11 },
  },
  series: [
    {
      name: 'Signups',
      type: 'line',
      smooth: true,
      symbol: 'circle',
      symbolSize: 6,
      showSymbol: dates.value.length <= 14,
      data: (stats.value?.signups ?? []).map((item) => item.count),
      lineStyle: { color: palette[0], width: 2.5 },
      itemStyle: { color: palette[0], borderColor: isDark.value ? '#19251B' : '#FFFEF7', borderWidth: 2 },
      areaStyle: { color: 'rgba(61, 116, 76, 0.14)' },
    },
  ],
}))

const txCountOption = computed<EChartsCoreOption>(() => ({
  grid: { left: 12, right: 16, top: 24, bottom: 8, containLabel: true },
  tooltip: { trigger: 'axis', ...tooltipStyle.value },
  xAxis: {
    type: 'category',
    data: dates.value,
    axisTick: { show: false },
    axisLine: { lineStyle: { color: splitLine.value } },
    axisLabel: { color: faint.value, fontSize: 11 },
  },
  yAxis: {
    type: 'value',
    minInterval: 1,
    splitLine: { lineStyle: { color: splitLine.value } },
    axisLabel: { color: faint.value, fontSize: 11 },
  },
  series: [
    {
      name: 'Transactions',
      type: 'bar',
      data: (stats.value?.transactions ?? []).map((item) => item.count),
      barMaxWidth: 18,
      itemStyle: { color: '#527C68', borderRadius: [4, 4, 0, 0] },
    },
  ],
}))

const volumeOption = computed<EChartsCoreOption>(() => {
  const rows = stats.value?.transactions ?? []
  const currencies = new Set<string>()
  for (const row of rows) {
    Object.keys(row.income).forEach((code) => currencies.add(code))
    Object.keys(row.expense).forEach((code) => currencies.add(code))
  }
  const kinds: { kind: 'income' | 'expense'; label: string }[] = [
    { kind: 'income', label: 'Income' },
    { kind: 'expense', label: 'Expense' },
  ]
  const series: Record<string, unknown>[] = []
  let colorIndex = 0
  const sortedCurrencies = [...currencies].sort()
  for (const code of sortedCurrencies) {
    for (const { kind, label } of kinds) {
      const hasValues = rows.some((row) => Number(row[kind][code] ?? 0) > 0)
      if (!hasValues) continue
      const color = palette[colorIndex % palette.length]
      series.push({
        name: `${label} · ${code}`,
        type: 'line',
        smooth: true,
        symbol: 'none',
        data: rows.map((row) => Number(row[kind][code] ?? 0)),
        lineStyle: { color, width: 2, type: kind === 'income' ? 'solid' : 'dashed' },
        itemStyle: { color },
      })
      colorIndex++
    }
  }
  return {
    grid: { left: 12, right: 16, top: 32, bottom: 8, containLabel: true },
    tooltip: { trigger: 'axis', ...tooltipStyle.value },
    legend: {
      top: 0,
      type: 'scroll',
      textStyle: { color: muted.value, fontSize: 11 },
      icon: 'roundRect',
      itemWidth: 12,
      itemHeight: 4,
    },
    xAxis: {
      type: 'category',
      data: dates.value,
      boundaryGap: false,
      axisTick: { show: false },
      axisLine: { lineStyle: { color: splitLine.value } },
      axisLabel: { color: faint.value, fontSize: 11 },
    },
    yAxis: {
      type: 'value',
      splitLine: { lineStyle: { color: splitLine.value } },
      axisLabel: { color: faint.value, fontSize: 11 },
    },
    series,
  }
})

const rolesOption = computed<EChartsCoreOption>(() => ({
  tooltip: { trigger: 'item', ...tooltipStyle.value },
  legend: {
    bottom: 0,
    textStyle: { color: muted.value, fontSize: 12 },
    icon: 'circle',
    itemWidth: 8,
    itemHeight: 8,
  },
  series: [
    {
      name: 'Roles',
      type: 'pie',
      radius: ['52%', '76%'],
      center: ['50%', '44%'],
      avoidLabelOverlap: true,
      itemStyle: { borderColor: isDark.value ? '#19251B' : '#FFFEF7', borderWidth: 3 },
      label: { show: false },
      data: (stats.value?.roles ?? []).map((item, index) => ({
        name: humanize(item.role),
        value: item.count,
        itemStyle: { color: palette[index % palette.length] },
      })),
    },
  ],
}))

const statusTone: Record<string, string> = {
  active: 'badge-success',
  pending: 'badge-warning',
  suspended: 'badge-danger',
  deleted: 'badge-neutral',
}
</script>

<template>
  <div>
    <div class="page-header">
      <div>
        <h1 class="page-title">Overview</h1>
        <p class="page-subtitle">Platform activity, growth and account health across CashFlow.</p>
      </div>
      <div class="page-actions">
        <div class="flex" role="group" aria-label="Date range">
          <button
            v-for="range in ranges"
            :key="range"
            type="button"
            class="btn btn-sm"
            :class="days === range ? 'btn-primary' : 'btn-secondary'"
            @click="days = range"
          >
            {{ range }} days
          </button>
        </div>
        <button type="button" class="btn btn-secondary btn-sm" :disabled="refreshing" @click="load()">
          <Icon name="refresh" :size="15" :class="{ spin: refreshing }" />
          Refresh
        </button>
      </div>
    </div>

    <div v-if="error" class="alert alert-error" style="margin-bottom: 16px">
      <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
      <span class="grow">{{ error }}</span>
      <button type="button" class="btn btn-sm btn-secondary" @click="load()">Retry</button>
    </div>

    <template v-if="loading">
      <div class="kpi-grid">
        <div v-for="index in 4" :key="index" class="card kpi">
          <div class="skeleton" style="height: 14px; width: 45%" />
          <div class="skeleton" style="height: 32px; width: 55%" />
          <div class="skeleton" style="height: 12px; width: 70%" />
        </div>
      </div>
      <div class="grid-2">
        <div class="card card-pad"><div class="skeleton" style="height: 280px" /></div>
        <div class="card card-pad"><div class="skeleton" style="height: 280px" /></div>
      </div>
    </template>

    <template v-else-if="stats">
      <div class="kpi-grid">
        <div class="card kpi">
          <div class="kpi-top">
            <span class="kpi-label">Total users</span>
            <span class="kpi-icon"><Icon name="users" :size="18" /></span>
          </div>
          <div class="kpi-value">{{ formatNumber(stats.totals.users) }}</div>
          <div class="kpi-foot">
            {{ formatNumber(stats.totals.active_users) }} active ·
            {{ formatNumber(stats.totals.verified_users) }} verified
          </div>
        </div>
        <div class="card kpi">
          <div class="kpi-top">
            <span class="kpi-label">New users · {{ days }}d</span>
            <span class="kpi-icon"><Icon name="trendUp" :size="18" /></span>
          </div>
          <div class="kpi-value">{{ formatNumber(stats.totals.new_users) }}</div>
          <div class="kpi-foot">
            {{ formatNumber(stats.totals.logged_in_users) }} signed in during this period
          </div>
        </div>
        <RouterLink to="/transactions" class="card kpi kpi-link">
          <div class="kpi-top">
            <span class="kpi-label">Transactions</span>
            <span class="kpi-icon"><Icon name="receipt" :size="18" /></span>
          </div>
          <div class="kpi-value">{{ formatNumber(stats.totals.transactions) }}</div>
          <div class="kpi-foot">Posted across all member accounts</div>
        </RouterLink>
        <RouterLink to="/accounts" class="card kpi kpi-link">
          <div class="kpi-top">
            <span class="kpi-label">Accounts</span>
            <span class="kpi-icon"><Icon name="wallet" :size="18" /></span>
          </div>
          <div class="kpi-value">{{ formatNumber(stats.totals.accounts) }}</div>
          <div class="kpi-foot">Open and archived member accounts</div>
        </RouterLink>
        <RouterLink to="/budgets" class="card kpi kpi-link">
          <div class="kpi-top">
            <span class="kpi-label">Budgets</span>
            <span class="kpi-icon"><Icon name="target" :size="18" /></span>
          </div>
          <div class="kpi-value">{{ formatNumber(stats.totals.budgets) }}</div>
          <div class="kpi-foot">Member spending plans</div>
        </RouterLink>
        <RouterLink to="/goals" class="card kpi kpi-link">
          <div class="kpi-top">
            <span class="kpi-label">Savings goals</span>
            <span class="kpi-icon"><Icon name="target" :size="18" /></span>
          </div>
          <div class="kpi-value">{{ formatNumber(stats.totals.savings_goals) }}</div>
          <div class="kpi-foot">Member savings progress</div>
        </RouterLink>
      </div>

      <div class="grid-2" style="margin-bottom: 16px">
        <div class="card">
          <div class="card-header">
            <div>
              <h2 class="card-title">New users</h2>
              <p class="card-subtitle">Daily signups over the last {{ days }} days</p>
            </div>
          </div>
          <div class="chart-body">
            <EChart :option="signupsOption" height="270px" />
          </div>
        </div>
        <div class="card">
          <div class="card-header">
            <div>
              <h2 class="card-title">Member mix</h2>
              <p class="card-subtitle">Accounts by role and status</p>
            </div>
          </div>
          <div class="chart-body">
            <EChart :option="rolesOption" height="200px" />
          </div>
          <div class="chart-legend-note" style="display: flex; flex-wrap: wrap; gap: 6px; padding-bottom: 18px">
            <span v-for="item in stats.statuses" :key="item.status" class="badge" :class="statusTone[item.status] || 'badge-neutral'">
              {{ humanize(item.status) }} · {{ formatNumber(item.count) }}
            </span>
          </div>
        </div>
      </div>

      <div class="grid-2-equal">
        <div class="card">
          <div class="card-header">
            <div>
              <h2 class="card-title">Transaction activity</h2>
              <p class="card-subtitle">Daily transaction count</p>
            </div>
          </div>
          <div class="chart-body">
            <EChart :option="txCountOption" height="260px" />
          </div>
        </div>
        <div class="card">
          <div class="card-header">
            <div>
              <h2 class="card-title">Income &amp; expense</h2>
              <p class="card-subtitle">Daily volume by currency · solid income, dashed expense</p>
            </div>
          </div>
          <div class="chart-body">
            <EChart :option="volumeOption" height="260px" />
          </div>
        </div>
      </div>
    </template>
  </div>
</template>

<style scoped>
.spin {
  animation: spin 0.8s linear infinite;
}

.kpi-link {
  color: inherit;
  transition: transform 140ms ease, box-shadow 140ms ease;
}

.kpi-link:hover {
  color: inherit;
  text-decoration: none;
  transform: translateY(-2px);
  box-shadow: var(--shadow-md);
}
</style>
