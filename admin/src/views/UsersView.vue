<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import BaseModal from '../components/BaseModal.vue'
import Icon from '../components/Icon.vue'
import PaginationBar from '../components/PaginationBar.vue'
import { api, buildQuery, errorMessage } from '../lib/api'
import { formatDateTime, formatNumber, humanize, relativeTime } from '../lib/format'
import { toast } from '../lib/toast'
import { useAuth } from '../stores/auth'
import type { AdminUser, Page, UserPayload, UserRole, UserStatus } from '../types'

const route = useRoute()
const router = useRouter()
const auth = useAuth()
const currentUserId = computed(() => auth.user.value?.user_id ?? -1)

const limit = 20
const page = ref(1)
const searchInput = ref('')
const appliedSearch = ref('')
const roleFilter = ref('')
const statusFilter = ref('')
const activeFilter = ref('')
const sort = ref<'created_at' | 'last_login' | 'email' | 'username' | 'user_id'>('created_at')
const order = ref<'asc' | 'desc'>('desc')

const loading = ref(true)
const error = ref('')
const users = ref<AdminUser[]>([])
const total = ref(0)
let requestSeq = 0
let searchTimer: number | undefined

const roles: UserRole[] = ['user', 'admin']
const statuses: UserStatus[] = ['active', 'pending', 'suspended', 'deleted']

const statusTone: Record<string, string> = {
  active: 'badge-success',
  pending: 'badge-warning',
  suspended: 'badge-danger',
  deleted: 'badge-neutral',
}

const hasFilters = computed(
  () =>
    Boolean(appliedSearch.value || roleFilter.value || statusFilter.value || activeFilter.value),
)

async function load(): Promise<void> {
  loading.value = true
  error.value = ''
  const seq = ++requestSeq
  try {
    const query = buildQuery({
      search: appliedSearch.value || null,
      role: roleFilter.value || null,
      status: statusFilter.value || null,
      is_active: activeFilter.value === '' ? null : activeFilter.value === 'true',
      skip: (page.value - 1) * limit,
      limit,
      sort: sort.value,
      order: order.value,
    })
    const data = await api<Page<AdminUser>>(`/admin/users${query}`)
    if (seq !== requestSeq) return
    users.value = data.items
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

watch([appliedSearch, roleFilter, statusFilter, activeFilter], () => {
  if (page.value !== 1) page.value = 1
  else void load()
})

watch([page, sort, order], () => void load())

async function openEditFromRoute(): Promise<void> {
  const raw = route.query.edit
  if (typeof raw !== 'string' || !/^\d+$/.test(raw)) return
  const id = Number(raw)
  try {
    const user = await api<AdminUser>(`/users/${id}`)
    openEdit(user)
  } catch (err) {
    toast.error(errorMessage(err))
  } finally {
    await router.replace({ path: '/users' })
  }
}

onMounted(async () => {
  await load()
  await openEditFromRoute()
})
onBeforeUnmount(() => window.clearTimeout(searchTimer))

function toggleSort(column: typeof sort.value): void {
  if (sort.value === column) {
    order.value = order.value === 'asc' ? 'desc' : 'asc'
  } else {
    sort.value = column
    order.value = column === 'username' || column === 'email' ? 'asc' : 'desc'
  }
  page.value = 1
}

function sortIndicator(column: typeof sort.value): string {
  if (sort.value !== column) return ''
  return order.value === 'asc' ? '▲' : '▼'
}

function clearFilters(): void {
  searchInput.value = ''
  appliedSearch.value = ''
  roleFilter.value = ''
  statusFilter.value = ''
  activeFilter.value = ''
  page.value = 1
}

// ---------- Create / edit dialog ----------
interface UserFormState {
  email: string
  username: string
  phone_number: string
  firebase_uid: string
  role: UserRole
  status: UserStatus
  is_active: boolean
  is_verified: boolean
}

const formOpen = ref(false)
const formMode = ref<'create' | 'edit'>('create')
const formTarget = ref<AdminUser | null>(null)
const formError = ref('')
const saving = ref(false)
const form = reactive<UserFormState>({
  email: '',
  username: '',
  phone_number: '',
  firebase_uid: '',
  role: 'user',
  status: 'active',
  is_active: true,
  is_verified: false,
})

const editingSelf = computed(
  () => formMode.value === 'edit' && formTarget.value?.user_id === currentUserId.value,
)

function openCreate(): void {
  formMode.value = 'create'
  formTarget.value = null
  formError.value = ''
  Object.assign(form, {
    email: '',
    username: '',
    phone_number: '',
    firebase_uid: '',
    role: 'user' as UserRole,
    status: 'active' as UserStatus,
    is_active: true,
    is_verified: false,
  })
  formOpen.value = true
}

function openEdit(user: AdminUser): void {
  formMode.value = 'edit'
  formTarget.value = user
  formError.value = ''
  Object.assign(form, {
    email: user.email ?? '',
    username: user.username ?? '',
    phone_number: user.phone_number ?? '',
    firebase_uid: user.firebase_uid ?? '',
    role: user.role,
    status: user.status,
    is_active: user.is_active,
    is_verified: user.is_verified,
  })
  formOpen.value = true
}

async function submitForm(): Promise<void> {
  formError.value = ''
  if (!form.email.trim()) {
    formError.value = 'Email is required.'
    return
  }
  saving.value = true
  try {
    if (formMode.value === 'create') {
      const payload: UserPayload = {
        email: form.email.trim(),
        username: form.username.trim() || null,
        phone_number: form.phone_number.trim() || null,
        role: form.role,
        status: form.status,
        is_active: form.is_active,
        is_verified: form.is_verified,
      }
      if (form.firebase_uid.trim()) payload.firebase_uid = form.firebase_uid.trim()
      const created = await api<AdminUser>('/users', {
        method: 'POST',
        body: JSON.stringify(payload),
      })
      toast.success(`Created user ${created.email || created.user_id}.`)
    } else if (formTarget.value) {
      const payload: UserPayload = {
        email: form.email.trim(),
        username: form.username.trim() || null,
        phone_number: form.phone_number.trim() || null,
        is_verified: form.is_verified,
      }
      if (form.firebase_uid.trim() && form.firebase_uid.trim() !== formTarget.value.firebase_uid) {
        payload.firebase_uid = form.firebase_uid.trim()
      }
      if (!editingSelf.value) {
        payload.role = form.role
        payload.status = form.status
        payload.is_active = form.is_active
      }
      await api<AdminUser>(`/users/${formTarget.value.user_id}`, {
        method: 'PATCH',
        body: JSON.stringify(payload),
      })
      toast.success(`Updated user ${formTarget.value.email || formTarget.value.user_id}.`)
    }
    formOpen.value = false
    await load()
  } catch (err) {
    formError.value = errorMessage(err)
  } finally {
    saving.value = false
  }
}

// ---------- Delete dialog ----------
const deleteTarget = ref<AdminUser | null>(null)
const deleting = ref(false)
const deleteError = ref('')

function openDelete(user: AdminUser): void {
  deleteTarget.value = user
  deleteError.value = ''
}

async function confirmDelete(): Promise<void> {
  if (!deleteTarget.value) return
  deleting.value = true
  deleteError.value = ''
  try {
    await api(`/users/${deleteTarget.value.user_id}`, { method: 'DELETE' })
    toast.success(`Deleted user ${deleteTarget.value.email || deleteTarget.value.user_id}.`)
    deleteTarget.value = null
    if (users.value.length === 1 && page.value > 1) page.value -= 1
    else await load()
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
        <h1 class="page-title">Users</h1>
        <p class="page-subtitle">
          Search members, manage roles and keep accounts in good standing.
        </p>
      </div>
      <div class="page-actions">
        <button type="button" class="btn btn-accent" @click="openCreate">
          <Icon name="plus" :size="17" />
          New user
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
            placeholder="Search email, username, phone or UID…"
            aria-label="Search users"
          />
        </div>
        <select v-model="roleFilter" class="select" aria-label="Filter by role">
          <option value="">All roles</option>
          <option v-for="role in roles" :key="role" :value="role">{{ humanize(role) }}</option>
        </select>
        <select v-model="statusFilter" class="select" aria-label="Filter by status">
          <option value="">All statuses</option>
          <option v-for="status in statuses" :key="status" :value="status">{{ humanize(status) }}</option>
        </select>
        <select v-model="activeFilter" class="select" aria-label="Filter by active state">
          <option value="">Active &amp; inactive</option>
          <option value="true">Active</option>
          <option value="false">Inactive</option>
        </select>
        <button v-if="hasFilters" type="button" class="btn btn-ghost btn-sm" @click="clearFilters">
          <Icon name="close" :size="15" />
          Clear
        </button>
        <span class="grow" />
        <span class="cell-sub">{{ formatNumber(total) }} users</span>
      </div>

      <div v-if="error" class="alert alert-error" style="margin: 16px 20px">
        <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
        <span class="grow">{{ error }}</span>
        <button type="button" class="btn btn-sm btn-secondary" @click="load()">Retry</button>
      </div>

      <div class="table-wrap">
        <table class="data">
          <thead>
            <tr>
              <th style="width: 70px">ID</th>
              <th>
                <button type="button" class="th-sort" @click="toggleSort('email')">
                  User <span class="sort-mark">{{ sortIndicator('email') }}</span>
                </button>
              </th>
              <th>Role</th>
              <th>Status</th>
              <th>Active</th>
              <th>Verified</th>
              <th>
                <button type="button" class="th-sort" @click="toggleSort('last_login')">
                  Last login <span class="sort-mark">{{ sortIndicator('last_login') }}</span>
                </button>
              </th>
              <th>
                <button type="button" class="th-sort" @click="toggleSort('created_at')">
                  Joined <span class="sort-mark">{{ sortIndicator('created_at') }}</span>
                </button>
              </th>
              <th style="text-align: right">Actions</th>
            </tr>
          </thead>
          <tbody v-if="loading">
            <tr v-for="index in 6" :key="index">
              <td v-for="col in 9" :key="col">
                <div class="skeleton" style="height: 14px; width: 80%" />
              </td>
            </tr>
          </tbody>
          <tbody v-else-if="users.length">
            <tr v-for="user in users" :key="user.user_id">
              <td class="mono cell-muted">#{{ user.user_id }}</td>
              <td>
                <RouterLink :to="`/users/${user.user_id}`" class="cell-strong">
                  {{ user.email || `User ${user.user_id}` }}
                </RouterLink>
                <div class="cell-sub">
                  {{ user.username || 'No username' }}
                  <template v-if="user.phone_number"> · {{ user.phone_number }}</template>
                </div>
              </td>
              <td>
                <span class="badge" :class="user.role === 'admin' ? 'badge-accent' : 'badge-neutral'">
                  {{ humanize(user.role) }}
                </span>
              </td>
              <td>
                <span class="badge" :class="statusTone[user.status] || 'badge-neutral'">
                  {{ humanize(user.status) }}
                </span>
              </td>
              <td>
                <span class="badge" :class="user.is_active ? 'badge-success' : 'badge-danger'">
                  <span class="badge-dot" />
                  {{ user.is_active ? 'Active' : 'Inactive' }}
                </span>
              </td>
              <td>
                <span v-if="user.is_verified" class="badge badge-success">
                  <Icon name="check" :size="12" /> Verified
                </span>
                <span v-else class="badge badge-neutral">Unverified</span>
              </td>
              <td class="cell-muted cell-nowrap" :title="formatDateTime(user.last_login)">
                {{ relativeTime(user.last_login) }}
              </td>
              <td class="cell-muted cell-nowrap" :title="formatDateTime(user.created_at)">
                {{ relativeTime(user.created_at) }}
              </td>
              <td>
                <div class="cell-actions">
                  <RouterLink
                    :to="`/users/${user.user_id}`"
                    class="btn-icon"
                    aria-label="View user"
                    title="View user"
                  >
                    <Icon name="eye" :size="17" />
                  </RouterLink>
                  <button
                    type="button"
                    class="btn-icon"
                    aria-label="Edit user"
                    title="Edit user"
                    @click="openEdit(user)"
                  >
                    <Icon name="edit" :size="16" />
                  </button>
                  <button
                    type="button"
                    class="btn-icon"
                    aria-label="Delete user"
                    title="Delete user"
                    :disabled="user.user_id === currentUserId"
                    @click="openDelete(user)"
                  >
                    <Icon name="trash" :size="16" />
                  </button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>

      <div v-if="!loading && !error && !users.length" class="empty-state">
        <div class="empty-state-icon"><Icon name="users" :size="22" /></div>
        <div class="empty-state-title">No users found</div>
        <div v-if="hasFilters">Try loosening the search or filters.</div>
        <div v-else>Create the first user to get started.</div>
      </div>

      <PaginationBar
        v-if="!loading && total > 0"
        v-model:page="page"
        :limit="limit"
        :total="total"
      />
    </div>

    <!-- Create / edit modal -->
    <BaseModal
      :open="formOpen"
      :title="formMode === 'create' ? 'New user' : 'Edit user'"
      size="lg"
      @close="formOpen = false"
    >
      <div v-if="formError" class="alert alert-error">
        <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
        <span>{{ formError }}</span>
      </div>
      <div v-if="editingSelf" class="alert alert-info">
        <Icon name="shield" :size="17" style="flex: none; margin-top: 1px" />
        <span>You are editing your own admin account. Role, status and active state are locked to prevent self-lockout.</span>
      </div>

      <div class="form-grid">
        <label class="field">
          <span class="field-label">Email *</span>
          <input v-model="form.email" type="email" class="input" placeholder="user@example.com" required />
        </label>
        <label class="field">
          <span class="field-label">Username</span>
          <input v-model="form.username" type="text" class="input" placeholder="jane.doe" />
        </label>
        <label class="field">
          <span class="field-label">Phone number</span>
          <input v-model="form.phone_number" type="tel" class="input" placeholder="+1 555 0100" />
        </label>
        <label class="field">
          <span class="field-label">Firebase UID</span>
          <input
            v-model="form.firebase_uid"
            type="text"
            class="input"
            :placeholder="formMode === 'create' ? 'Leave blank to pre-provision' : ''"
          />
          <span class="field-hint">
            {{
              formMode === 'create'
                ? 'Leave blank to let the first Firebase sign-in with this email claim the account.'
                : 'Linked Firebase account identifier.'
            }}
          </span>
        </label>
        <label class="field">
          <span class="field-label">Role</span>
          <select v-model="form.role" class="select" :disabled="editingSelf">
            <option v-for="role in roles" :key="role" :value="role">{{ humanize(role) }}</option>
          </select>
        </label>
        <label class="field">
          <span class="field-label">Status</span>
          <select v-model="form.status" class="select" :disabled="editingSelf">
            <option v-for="status in statuses" :key="status" :value="status">
              {{ humanize(status) }}
            </option>
          </select>
        </label>
        <div class="flex span-2" style="gap: 24px; flex-wrap: wrap">
          <label class="checkbox-row">
            <input v-model="form.is_active" type="checkbox" :disabled="editingSelf" />
            Active (can sign in)
          </label>
          <label class="checkbox-row">
            <input v-model="form.is_verified" type="checkbox" />
            Verified
          </label>
        </div>
      </div>

      <template #footer>
        <button type="button" class="btn btn-secondary" @click="formOpen = false">Cancel</button>
        <button type="button" class="btn btn-accent" :disabled="saving" @click="submitForm">
          <span v-if="saving" class="spinner" style="border-top-color: currentColor" />
          {{ formMode === 'create' ? 'Create user' : 'Save changes' }}
        </button>
      </template>
    </BaseModal>

    <!-- Delete confirm modal -->
    <BaseModal
      :open="deleteTarget !== null"
      title="Delete user"
      size="sm"
      @close="deleteTarget = null"
    >
      <div v-if="deleteError" class="alert alert-error" style="margin-bottom: 10px">
        <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
        <span>{{ deleteError }}</span>
      </div>
      <p>
        Delete <strong>{{ deleteTarget?.email || `user #${deleteTarget?.user_id}` }}</strong>?
        Their accounts, transactions, budgets and other data will be permanently removed.
        This cannot be undone.
      </p>
      <template #footer>
        <button type="button" class="btn btn-secondary" @click="deleteTarget = null">Cancel</button>
        <button type="button" class="btn btn-solid-danger" :disabled="deleting" @click="confirmDelete">
          <span v-if="deleting" class="spinner" style="border-top-color: #fff; border-color: rgba(255,255,255,0.35)" />
          Delete user
        </button>
      </template>
    </BaseModal>
  </div>
</template>

<style scoped>
.th-sort {
  background: none;
  border: none;
  padding: 0;
  font: inherit;
  color: inherit;
  letter-spacing: inherit;
  text-transform: inherit;
  display: inline-flex;
  align-items: center;
  gap: 4px;
  cursor: pointer;
}

.th-sort:hover {
  color: var(--ink);
}

.sort-mark {
  font-size: 9px;
  color: var(--accent);
}
</style>
