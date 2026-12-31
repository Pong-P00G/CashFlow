<script setup lang="ts">
import { onBeforeUnmount, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import ToastHost from './components/ToastHost.vue'
import { useAuth } from './stores/auth'

const router = useRouter()
const auth = useAuth()

function onUnauthorized(): void {
  auth.handleUnauthorized()
  if (router.currentRoute.value.name !== 'login') {
    router.replace({ name: 'login' })
  }
}

onMounted(() => window.addEventListener('admin:unauthorized', onUnauthorized))
onBeforeUnmount(() => window.removeEventListener('admin:unauthorized', onUnauthorized))
</script>

<template>
  <RouterView />
  <ToastHost />
</template>
