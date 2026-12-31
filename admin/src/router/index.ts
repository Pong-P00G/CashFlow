import { createRouter, createWebHistory } from 'vue-router'
import { useAuth } from '../stores/auth'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/login',
      name: 'login',
      component: () => import('../views/LoginView.vue'),
      meta: { public: true, title: 'Sign in' },
    },
    {
      path: '/',
      component: () => import('../components/AppShell.vue'),
      children: [
        {
          path: '',
          name: 'overview',
          component: () => import('../views/OverviewView.vue'),
          meta: { title: 'Overview' },
        },
        {
          path: 'users',
          name: 'users',
          component: () => import('../views/UsersView.vue'),
          meta: { title: 'Users' },
        },
        {
          path: 'users/:id(\\d+)',
          name: 'user-detail',
          component: () => import('../views/UserDetailView.vue'),
          meta: { title: 'User details' },
        },
        {
          path: 'currencies',
          name: 'currencies',
          component: () => import('../views/CurrenciesView.vue'),
          meta: { title: 'Currencies' },
        },
        {
          path: 'accounts',
          name: 'accounts',
          component: () => import('../views/ManagementListView.vue'),
          meta: { title: 'Accounts', resource: 'accounts' },
        },
        {
          path: 'transactions',
          name: 'transactions',
          component: () => import('../views/ManagementListView.vue'),
          meta: { title: 'Transactions', resource: 'transactions' },
        },
        {
          path: 'budgets',
          name: 'budgets',
          component: () => import('../views/ManagementListView.vue'),
          meta: { title: 'Budgets', resource: 'budgets' },
        },
        {
          path: 'goals',
          name: 'goals',
          component: () => import('../views/ManagementListView.vue'),
          meta: { title: 'Savings goals', resource: 'goals' },
        },
        {
          path: 'audit',
          name: 'audit',
          component: () => import('../views/AuditLogView.vue'),
          meta: { title: 'Audit log' },
        },
      ],
    },
    {
      path: '/:pathMatch(.*)*',
      redirect: '/',
    },
  ],
})

router.beforeEach(async (to) => {
  const auth = useAuth()
  if (!auth.state.ready) await auth.fetchMe()

  const isPublic = to.meta.public === true
  if (!isPublic && !auth.isAdmin.value) {
    return {
      name: 'login',
      query: to.fullPath && to.fullPath !== '/' ? { next: to.fullPath } : {},
    }
  }
  if (to.name === 'login' && auth.isAdmin.value) {
    return { name: 'overview' }
  }
  return true
})

router.afterEach((to) => {
  const title = typeof to.meta.title === 'string' ? to.meta.title : ''
  document.title = title ? `${title} · CashFlow Admin` : 'CashFlow Admin'
})

export default router
