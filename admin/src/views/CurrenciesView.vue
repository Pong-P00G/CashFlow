<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import BaseModal from '../components/BaseModal.vue'
import Icon from '../components/Icon.vue'
import PaginationBar from '../components/PaginationBar.vue'
import { api, errorMessage } from '../lib/api'
import { formatDateTime } from '../lib/format'
import { toast } from '../lib/toast'
import type { Currency } from '../types'

const loading = ref(true)
const error = ref('')
const currencies = ref<Currency[]>([])
const search = ref('')

const page = ref(1)
const limit = 12

const filtered = computed(() => {
  const term = search.value.trim().toLowerCase()
  if (!term) return currencies.value
  return currencies.value.filter(
    (item) =>
      item.code.toLowerCase().includes(term) ||
      item.name.toLowerCase().includes(term) ||
      (item.symbol ?? '').toLowerCase().includes(term),
  )
})

const paged = computed(() => {
  const start = (page.value - 1) * limit
  return filtered.value.slice(start, start + limit)
})

async function load(): Promise<void> {
  loading.value = true
  error.value = ''
  try {
    currencies.value = await api<Currency[]>('/currencies?limit=500')
  } catch (err) {
    error.value = errorMessage(err)
  } finally {
    loading.value = false
  }
}

onMounted(() => void load())

// ---------- Create / edit ----------
interface CurrencyFormState {
  code: string
  name: string
  symbol: string
  decimal_places: number
}

const formOpen = ref(false)
const formMode = ref<'create' | 'edit'>('create')
const formTarget = ref<Currency | null>(null)
const formError = ref('')
const saving = ref(false)
const form = reactive<CurrencyFormState>({ code: '', name: '', symbol: '', decimal_places: 2 })

function openCreate(): void {
  formMode.value = 'create'
  formTarget.value = null
  formError.value = ''
  Object.assign(form, { code: '', name: '', symbol: '', decimal_places: 2 })
  formOpen.value = true
}

function openEdit(currency: Currency): void {
  formMode.value = 'edit'
  formTarget.value = currency
  formError.value = ''
  Object.assign(form, {
    code: currency.code,
    name: currency.name,
    symbol: currency.symbol ?? '',
    decimal_places: currency.decimal_places,
  })
  formOpen.value = true
}

async function submitForm(): Promise<void> {
  formError.value = ''
  const code = form.code.trim().toUpperCase()
  const name = form.name.trim()
  if (!code || !name) {
    formError.value = 'Code and name are required.'
    return
  }
  const decimals = Number(form.decimal_places)
  if (!Number.isInteger(decimals) || decimals < 0 || decimals > 6) {
    formError.value = 'Decimal places must be a whole number between 0 and 6.'
    return
  }
  saving.value = true
  try {
    const payload = {
      code,
      name,
      symbol: form.symbol.trim() || null,
      decimal_places: decimals,
    }
    if (formMode.value === 'create') {
      const created = await api<Currency>('/currencies', {
        method: 'POST',
        body: JSON.stringify(payload),
      })
      toast.success(`Created currency ${created.code}.`)
    } else if (formTarget.value) {
      await api<Currency>(`/currencies/${formTarget.value.currency_id}`, {
        method: 'PATCH',
        body: JSON.stringify(payload),
      })
      toast.success(`Updated currency ${code}.`)
    }
    formOpen.value = false
    await load()
  } catch (err) {
    formError.value = errorMessage(err)
  } finally {
    saving.value = false
  }
}

// ---------- Delete ----------
const deleteTarget = ref<Currency | null>(null)
const deleting = ref(false)
const deleteError = ref('')

function openDelete(currency: Currency): void {
  deleteTarget.value = currency
  deleteError.value = ''
}

async function confirmDelete(): Promise<void> {
  if (!deleteTarget.value) return
  deleting.value = true
  deleteError.value = ''
  try {
    await api(`/currencies/${deleteTarget.value.currency_id}`, { method: 'DELETE' })
    toast.success(`Deleted currency ${deleteTarget.value.code}.`)
    deleteTarget.value = null
    if (paged.value.length === 1 && page.value > 1) page.value -= 1
    await load()
  } catch (err) {
    deleteError.value = errorMessage(err)
  } finally {
    deleting.value = false
  }
}
</script>

<template>
  <div>
    <div class="page-header">
      <div>
        <h1 class="page-title">Currencies</h1>
        <p class="page-subtitle">
          Currencies available across accounts, transactions, budgets and goals.
        </p>
      </div>
      <div class="page-actions">
        <button type="button" class="btn btn-secondary" :disabled="loading" @click="load()">
          <Icon name="refresh" :size="15" />
          Refresh
        </button>
        <button type="button" class="btn btn-accent" @click="openCreate">
          <Icon name="plus" :size="17" />
          New currency
        </button>
      </div>
    </div>

    <div v-if="error" class="alert alert-error" style="margin-bottom: 16px">
      <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
      <span class="grow">{{ error }}</span>
      <button type="button" class="btn btn-sm btn-secondary" @click="load()">Retry</button>
    </div>

    <div class="card">
      <div class="toolbar">
        <div class="input-icon-wrap">
          <Icon name="search" :size="16" />
          <input
            v-model="search"
            type="search"
            class="input"
            placeholder="Search code, name or symbol…"
            aria-label="Search currencies"
          />
        </div>
        <span class="grow" />
        <span class="cell-sub">{{ filtered.length }} currencies</span>
      </div>

      <div class="table-wrap">
        <table class="data">
          <thead>
            <tr>
              <th style="width: 70px">ID</th>
              <th>Code</th>
              <th>Name</th>
              <th>Symbol</th>
              <th>Decimals</th>
              <th>Created</th>
              <th style="text-align: right">Actions</th>
            </tr>
          </thead>
          <tbody v-if="loading">
            <tr v-for="index in 5" :key="index">
              <td v-for="col in 7" :key="col"><div class="skeleton" style="height: 14px; width: 75%" /></td>
            </tr>
          </tbody>
          <tbody v-else-if="paged.length">
            <tr v-for="currency in paged" :key="currency.currency_id">
              <td class="mono cell-muted">#{{ currency.currency_id }}</td>
              <td><span class="badge badge-accent mono">{{ currency.code }}</span></td>
              <td class="cell-strong">{{ currency.name }}</td>
              <td class="mono">{{ currency.symbol || '—' }}</td>
              <td class="cell-muted">{{ currency.decimal_places }}</td>
              <td class="cell-muted cell-nowrap">{{ formatDateTime(currency.created_at) }}</td>
              <td>
                <div class="cell-actions">
                  <button
                    type="button"
                    class="btn-icon"
                    aria-label="Edit currency"
                    title="Edit currency"
                    @click="openEdit(currency)"
                  >
                    <Icon name="edit" :size="16" />
                  </button>
                  <button
                    type="button"
                    class="btn-icon"
                    aria-label="Delete currency"
                    title="Delete currency"
                    @click="openDelete(currency)"
                  >
                    <Icon name="trash" :size="16" />
                  </button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div v-if="!loading && !error && !paged.length" class="empty-state">
        <div class="empty-state-icon"><Icon name="coins" :size="22" /></div>
        <div class="empty-state-title">{{ search ? 'No matching currencies' : 'No currencies yet' }}</div>
        <div>{{ search ? 'Try a different search term.' : 'Add a currency to get started.' }}</div>
      </div>

      <PaginationBar v-if="!loading && filtered.length > 0" v-model:page="page" :limit="limit" :total="filtered.length" />
    </div>

    <BaseModal :open="formOpen" :title="formMode === 'create' ? 'New currency' : 'Edit currency'" @close="formOpen = false">
      <div v-if="formError" class="alert alert-error">
        <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
        <span>{{ formError }}</span>
      </div>
      <div class="form-grid">
        <label class="field">
          <span class="field-label">Code *</span>
          <input v-model="form.code" type="text" class="input mono" maxlength="10" placeholder="USD" required />
          <span class="field-hint">ISO 4217 code, usually 3 letters.</span>
        </label>
        <label class="field">
          <span class="field-label">Name *</span>
          <input v-model="form.name" type="text" class="input" placeholder="US Dollar" required />
        </label>
        <label class="field">
          <span class="field-label">Symbol</span>
          <input v-model="form.symbol" type="text" class="input" maxlength="8" placeholder="$" />
        </label>
        <label class="field">
          <span class="field-label">Decimal places</span>
          <input v-model.number="form.decimal_places" type="number" class="input" min="0" max="6" step="1" />
        </label>
      </div>
      <template #footer>
        <button type="button" class="btn btn-secondary" @click="formOpen = false">Cancel</button>
        <button type="button" class="btn btn-accent" :disabled="saving" @click="submitForm">
          <span v-if="saving" class="spinner" style="border-top-color: currentColor" />
          {{ formMode === 'create' ? 'Create currency' : 'Save changes' }}
        </button>
      </template>
    </BaseModal>

    <BaseModal :open="deleteTarget !== null" title="Delete currency" size="sm" @close="deleteTarget = null">
      <div v-if="deleteError" class="alert alert-error">
        <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
        <span>{{ deleteError }}</span>
      </div>
      <p>
        Delete <strong>{{ deleteTarget?.code }}</strong> ({{ deleteTarget?.name }})?
        Accounts or transactions referencing this currency code may be affected.
      </p>
      <template #footer>
        <button type="button" class="btn btn-secondary" @click="deleteTarget = null">Cancel</button>
        <button type="button" class="btn btn-solid-danger" :disabled="deleting" @click="confirmDelete">
          <span v-if="deleting" class="spinner" style="border-top-color: #fff; border-color: rgba(255,255,255,0.35)" />
          Delete currency
        </button>
      </template>
    </BaseModal>
  </div>
</template>
