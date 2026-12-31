<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from './Icon.vue'
import { useAuth } from '../stores/auth'
import { useTheme } from '../lib/theme'
import { toast } from '../lib/toast'

const route = useRoute()
const router = useRouter()
const auth = useAuth()
const { isDark, toggle } = useTheme()
const sidebarOpen = ref(false)

const navItems = [
  { to: '/', name: 'overview', label: 'Overview', icon: 'dashboard' },
  { to: '/users', name: 'users', label: 'Users', icon: 'users' },
  { to: '/accounts', name: 'accounts', label: 'Accounts', icon: 'wallet' },
  { to: '/transactions', name: 'transactions', label: 'Transactions', icon: 'receipt' },
  { to: '/budgets', name: 'budgets', label: 'Budgets', icon: 'target' },
  { to: '/goals', name: 'goals', label: 'Savings goals', icon: 'target' },
  { to: '/currencies', name: 'currencies', label: 'Currencies', icon: 'coins' },
  { to: '/audit', name: 'audit', label: 'Audit log', icon: 'audit' },
]

const pageTitle = computed(() => {
  if (route.name === 'user-detail') return 'User details'
  return typeof route.meta.title === 'string' ? route.meta.title : 'Admin'
})

const displayName = computed(
  () => auth.user.value?.username || auth.user.value?.email || 'Admin',
)

const initials = computed(() => {
  const source = displayName.value.trim()
  return source ? source.slice(0, 2).toUpperCase() : 'AD'
})

watch(
  () => route.fullPath,
  () => {
    sidebarOpen.value = false
  },
)

async function onLogout(): Promise<void> {
  await auth.logout()
  toast.success('Signed out.')
  await router.replace({ name: 'login' })
}
</script>

<template>
  <div class="shell">
    <div v-if="sidebarOpen" class="sidebar-scrim" @click="sidebarOpen = false" />
    <aside class="sidebar" :class="{ open: sidebarOpen }">
      <RouterLink to="/" class="brand">
        <span class="brand-mark"><Icon name="trendUp" :size="20" :stroke-width="2.2" /></span>
        <span>
          <div class="brand-name">CashFlow</div>
          <div class="brand-sub">Admin panel</div>
        </span>
      </RouterLink>

      <div class="nav-section-label">Workspace</div>
      <nav aria-label="Main navigation">
        <RouterLink
          v-for="item in navItems"
          :key="item.name"
          :to="item.to"
          class="nav-link"
          :class="{ 'router-link-active': route.name === item.name, 'router-link-exact-active': route.name === item.name }"
        >
          <Icon :name="item.icon" :size="18" />
          <span>{{ item.label }}</span>
        </RouterLink>
      </nav>

      <div class="sidebar-footer">
        <div class="sidebar-user">
          <div class="avatar">{{ initials }}</div>
          <div class="sidebar-user-meta">
            <div class="sidebar-user-name">{{ displayName }}</div>
            <div class="sidebar-user-email">{{ auth.user.value?.email || 'Administrator' }}</div>
          </div>
        </div>
        <div class="flex" style="gap: 4px">
          <button
            type="button"
            class="btn-icon"
            :aria-label="isDark ? 'Switch to light theme' : 'Switch to dark theme'"
            :title="isDark ? 'Light theme' : 'Dark theme'"
            @click="toggle"
          >
            <Icon :name="isDark ? 'sun' : 'moon'" :size="18" />
          </button>
          <button type="button" class="btn btn-ghost btn-sm grow" style="justify-content: flex-start" @click="onLogout">
            <Icon name="logout" :size="16" />
            Sign out
          </button>
        </div>
      </div>
    </aside>

    <div class="main">
      <header class="topbar">
        <div class="flex">
          <button
            type="button"
            class="btn-icon mobile-menu-btn"
            aria-label="Open navigation"
            @click="sidebarOpen = true"
          >
            <Icon name="menu" :size="20" />
          </button>
          <span class="topbar-title">{{ pageTitle }}</span>
        </div>
        <div class="topbar-actions">
          <span class="badge badge-accent role-badge">
            <Icon name="shield" :size="12" />
            {{ auth.user.value?.role || 'admin' }}
          </span>
        </div>
      </header>
      <main class="content">
        <RouterView />
      </main>
    </div>
  </div>
</template>
