<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from '../components/Icon.vue'
import { isFirebaseConfigured } from '../lib/firebase'
import { toast } from '../lib/toast'
import { useAuth } from '../stores/auth'

const route = useRoute()
const router = useRouter()
const auth = useAuth()

const email = ref('')
const password = ref('')
const showPassword = ref(false)
const error = ref('')

const canSubmit = computed(
  () => isFirebaseConfigured && email.value.trim().length > 0 && password.value.length > 0 && !auth.loading.value,
)

async function onSubmit(): Promise<void> {
  error.value = ''
  if (!canSubmit.value) return
  try {
    await auth.login(email.value, password.value)
    toast.success('Welcome back.')
    const next = typeof route.query.next === 'string' && route.query.next.startsWith('/') ? route.query.next : '/'
    await router.replace(next)
  } catch (err) {
    error.value = err instanceof Error ? err.message : 'Sign-in failed. Try again.'
  }
}
</script>

<template>
  <div class="login-page">
    <section class="login-hero">
      <RouterLink to="/login" class="brand" style="text-decoration: none; color: inherit">
        <span class="brand-mark"><Icon name="trendUp" :size="20" :stroke-width="2.2" /></span>
        <span>
          <div class="brand-name">CashFlow</div>
          <div class="brand-sub">Admin panel</div>
        </span>
      </RouterLink>
      <div>
        <h2 class="login-hero-title">Keep every <em>account</em> in order.</h2>
        <p class="login-hero-copy">
          Review growth, manage members, curate currencies and follow every admin
          action from one calm workspace.
        </p>
      </div>
      <div class="login-hero-foot">CashFlow · Personal finance administration</div>
    </section>

    <section class="login-panel">
      <div class="login-card">
        <h1>Admin sign in</h1>
        <p class="login-sub">Use the email and password of an administrator account.</p>

        <div v-if="!isFirebaseConfigured" class="alert alert-warning" style="margin-bottom: 16px">
          <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
          <span>
            Firebase is not configured. Copy <code>admin/.env.example</code> to
            <code>admin/.env</code>, fill in the <code>VITE_FIREBASE_*</code> values from
            your Firebase web app and restart the dev server.
          </span>
        </div>

        <form class="login-form" @submit.prevent="onSubmit">
          <div v-if="error" class="alert alert-error" role="alert">
            <Icon name="alert" :size="17" style="flex: none; margin-top: 1px" />
            <span>{{ error }}</span>
          </div>

          <label class="field">
            <span class="field-label">Email address</span>
            <input
              v-model="email"
              type="email"
              class="input"
              autocomplete="username"
              placeholder="admin@example.com"
              required
            />
          </label>

          <label class="field">
            <span class="field-label">Password</span>
            <div style="position: relative">
              <input
                v-model="password"
                :type="showPassword ? 'text' : 'password'"
                class="input"
                autocomplete="current-password"
                placeholder="••••••••"
                style="padding-right: 42px"
                required
              />
              <button
                type="button"
                class="btn-icon"
                style="position: absolute; right: 3px; top: 50%; transform: translateY(-50%)"
                :aria-label="showPassword ? 'Hide password' : 'Show password'"
                @click="showPassword = !showPassword"
              >
                <Icon :name="showPassword ? 'lock' : 'eye'" :size="17" />
              </button>
            </div>
          </label>

          <button type="submit" class="btn btn-accent login-btn" :disabled="!canSubmit">
            <span v-if="auth.loading.value" class="spinner" style="border-top-color: currentColor; border-color: rgba(255,255,255,0.35); border-top-color: #fff" />
            <span>{{ auth.loading.value ? 'Signing in…' : 'Sign in' }}</span>
          </button>
        </form>

        <p class="login-footnote">
          Sessions last 7 days on this device. Only accounts with the
          <strong>admin</strong> role can open this panel.
        </p>
      </div>
    </section>
  </div>
</template>
