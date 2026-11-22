<script setup>
import { computed, ref } from 'vue'
import { api, currentAccount } from '../api'

const permissions = new Set(currentAccount()?.permissions || [])
const canReview = computed(() => permissions.has('membership.user.verify'))
const userId = ref('')
const status = ref('verified')
const note = ref('')
const events = ref([])
const loading = ref(false)
const busy = ref(false)
const error = ref('')
const toast = ref('')

const statusLabels = { unverified: '未认证', verified: '已认证', rejected: '已拒绝' }

function errorMessage(err, fallback) {
  return err.response?.data?.error?.message || err.response?.data?.detail || fallback
}

async function loadHistory() {
  const id = Number(userId.value)
  if (!Number.isInteger(id) || id < 1) {
    error.value = '请输入有效的会员编号。'
    return
  }
  loading.value = true
  error.value = ''
  try {
    const result = await api.get(`/api/v1/membership/users/${id}/verifications`)
    events.value = result.items || []
  } catch (err) { error.value = errorMessage(err, '读取实名审核记录失败。') }
  finally { loading.value = false }
}

async function submitReview() {
  const id = Number(userId.value)
  if (!Number.isInteger(id) || id < 1) {
    error.value = '请输入有效的会员编号。'
    return
  }
  if (!note.value.trim()) {
    error.value = '请填写审核说明。'
    return
  }
  busy.value = true
  error.value = ''
  toast.value = ''
  try {
    await api.post(`/api/v1/membership/users/${id}/verifications`, {
      real_name_status: status.value,
      note: note.value.trim(),
    })
    note.value = ''
    toast.value = '审核结果和说明已保存到实名审核记录。'
    await loadHistory()
  } catch (err) { error.value = errorMessage(err, '提交实名审核失败。') }
  finally { busy.value = false }
}
</script>

<template>
  <div class="page-heading">
    <div><p class="eyebrow">MEMBERSHIP · VERIFICATION</p><h1>实名审核</h1><p class="page-description">每次审核都会记录原状态、审核结果、审核人、时间和说明；驳回原因可以在审核历史中追溯。</p></div>
  </div>
  <section v-if="canReview" class="action-card">
    <div class="action-heading"><div><span class="mini-label">客服审核</span><h2>处理实名申请</h2></div><span class="action-symbol">✓</span></div>
    <form class="form-grid" @submit.prevent="submitReview">
      <label>会员编号<input v-model="userId" type="number" min="1" required placeholder="输入需要审核的会员编号" /></label>
      <label>审核结果<select v-model="status"><option value="verified">通过实名审核</option><option value="rejected">驳回申请</option></select></label>
      <label class="wide-field">审核说明<textarea v-model.trim="note" rows="3" maxlength="500" required :placeholder="status === 'rejected' ? '请说明驳回原因，便于会员补充材料' : '记录核对依据或审核情况'" /></label>
      <div class="form-submit"><button class="button button-primary" :disabled="busy">{{ busy ? '正在保存…' : '提交审核' }} <span>→</span></button></div>
    </form>
  </section>
  <div v-if="toast" class="notice notice-success">{{ toast }}</div>
  <div v-if="error" class="notice notice-error"><strong>操作未完成</strong><span>{{ error }}</span></div>
  <section class="data-card">
    <div class="data-toolbar"><div><span class="mini-label">审核历史</span><p>按会员编号查询审核记录</p></div><button class="button button-quiet" :disabled="loading" @click="loadHistory">{{ loading ? '正在读取…' : '查询历史' }}</button></div>
    <label class="verification-lookup">会员编号<input v-model="userId" type="number" min="1" placeholder="输入会员编号" @keyup.enter="loadHistory" /></label>
    <div v-if="loading" class="empty-state"><div class="loading-ring"></div><p>正在读取审核历史…</p></div>
    <div v-else-if="events.length" class="table-scroll"><table><thead><tr><th>审核时间</th><th>原状态</th><th>审核结果</th><th>审核人</th><th>审核说明</th></tr></thead><tbody><tr v-for="event in events" :key="event.verification_event_id"><td>{{ event.reviewed_at }}</td><td>{{ statusLabels[event.previous_status] || event.previous_status }}</td><td>{{ statusLabels[event.reviewed_status] || event.reviewed_status }}</td><td>{{ event.reviewer_username }} (#{{ event.reviewer_account_id }})</td><td class="wrap-cell">{{ event.note }}</td></tr></tbody></table></div>
    <div v-else class="empty-state"><span class="empty-icon">⌕</span><p>暂无审核记录</p><small>输入会员编号后查询，处理结果会自动出现在这里。</small></div>
  </section>
</template>
