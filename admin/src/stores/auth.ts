import { computed, reactive } from 'vue'
import {
  signInWithEmailAndPassword,
  signOut,
  type AuthError,
} from 'firebase/auth'
import { api } from '../lib/api'
import { firebaseAuth, isFirebaseConfigured } from '../lib/firebase'
import type { AdminUser } from '../types'

interface AuthState {
  user: AdminUser | null
  ready: boolean
  loading: boolean
}

const state = reactive<AuthState>({ user: null, ready: false, loading: false })

function firebaseErrorMessage(error: unknown): string {
  const code = (error as AuthError | undefined)?.code ?? ''
  switch (code) {
    case 'auth/invalid-credential':
    case 'auth/invalid-login-credentials':
    case 'auth/wrong-password':
    case 'auth/user-not-found':
      return 'Email or password is incorrect.'
    case 'auth/invalid-email':
      return 'That email address is not valid.'
    case 'auth/user-disabled':
      return 'This account has been disabled.'
    case 'auth/too-many-requests':
      return 'Too many attempts. Try again later.'
    case 'auth/network-request-failed':
      return 'Network error. Check your connection and try again.'
    case 'auth/operation-not-allowed':
      return 'Email/password sign-in is not enabled in the Firebase console.'
    case 'auth/unauthorized-domain':
      return 'This domain is not authorised in Firebase Auth settings.'
    case 'auth/invalid-api-key':
    case 'auth/app-not-authorized':
      return 'Firebase configuration is not valid. Check admin/.env.'
    default:
      return error instanceof Error && error.message
        ? error.message
        : 'Sign-in failed. Try again.'
  }
}

async function fetchMe(): Promise<void> {
  try {
    state.user = await api<AdminUser>('/auth/me')
  } catch {
    state.user = null
  } finally {
    state.ready = true
  }
}

async function login(email: string, password: string): Promise<void> {
  if (!isFirebaseConfigured || !firebaseAuth) {
    throw new Error(
      'Firebase is not configured. Copy admin/.env.example to admin/.env and fill in the VITE_FIREBASE_* values.',
    )
  }
  state.loading = true
  try {
    let idToken: string
    try {
      const credential = await signInWithEmailAndPassword(
        firebaseAuth,
        email.trim(),
        password,
      )
      idToken = await credential.user.getIdToken()
    } catch (error) {
      throw new Error(firebaseErrorMessage(error))
    }

    const session = await api<{ user: AdminUser; expires_in: number }>(
      '/auth/session',
      {
        method: 'POST',
        body: JSON.stringify({ id_token: idToken }),
      },
    )

    if (session.user.role !== 'admin') {
      await api('/auth/logout', { method: 'POST' }).catch(() => undefined)
      await signOut(firebaseAuth).catch(() => undefined)
      throw new Error('This account does not have admin access.')
    }

    state.user = session.user
    state.ready = true
  } finally {
    state.loading = false
  }
}

async function logout(): Promise<void> {
  try {
    await api('/auth/logout', { method: 'POST' })
  } catch {
    // Clear local state even if the request fails.
  }
  try {
    if (isFirebaseConfigured && firebaseAuth) await signOut(firebaseAuth)
  } catch {
    // Ignore Firebase sign-out errors.
  }
  state.user = null
}

function handleUnauthorized(): void {
  state.user = null
}

export function useAuth() {
  return {
    state,
    user: computed(() => state.user),
    isAdmin: computed(() => state.user?.role === 'admin'),
    ready: computed(() => state.ready),
    loading: computed(() => state.loading),
    fetchMe,
    login,
    logout,
    handleUnauthorized,
  }
}
