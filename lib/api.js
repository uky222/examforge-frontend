const API_URL = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:5000'

function getToken() {
  if (typeof window === 'undefined') return null
  return localStorage.getItem('examforge_token')
}

async function apiFetch(path, options = {}) {
  const token = getToken()
  const res = await fetch(`${API_URL}${path}`, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...options.headers
    }
  })

  // Token expired — clear and redirect to login
  if (res.status === 401) {
    localStorage.removeItem('examforge_token')
    localStorage.removeItem('examforge_user')
    window.location.href = '/login'
    return
  }

  const data = await res.json()
  if (!res.ok) throw new Error(data.error || 'Something went wrong')
  return data
}

// ── AUTH ──────────────────────────────────────────────────
export const auth = {
  signup: (body) => apiFetch('/api/auth/signup', { method: 'POST', body: JSON.stringify(body) }),
  login:  (body) => apiFetch('/api/auth/login',  { method: 'POST', body: JSON.stringify(body) }),
  logout: ()     => apiFetch('/api/auth/logout',  { method: 'POST' })
}

// ── SUBJECTS ──────────────────────────────────────────────
export const subjects = {
  getAll:  ()           => apiFetch('/api/subjects'),
  create:  (body)       => apiFetch('/api/subjects', { method: 'POST', body: JSON.stringify(body) }),
  update:  (id, body)   => apiFetch(`/api/subjects/${id}`, { method: 'PATCH', body: JSON.stringify(body) }),
  delete:  (id)         => apiFetch(`/api/subjects/${id}`, { method: 'DELETE' })
}

// ── TOPICS ────────────────────────────────────────────────
export const topics = {
  getAll:       (subjectId) => apiFetch(`/api/topics?subject_id=${subjectId}`),
  updateStatus: (id, status) => apiFetch(`/api/topics/${id}/status`, { method: 'PATCH', body: JSON.stringify({ status }) })
}

// ── PYQs ──────────────────────────────────────────────────
export const pyqs = {
  getAll: (subjectId) => apiFetch(`/api/pyqs?subject_id=${subjectId}`),
  upload: (subjectId, file) => {
    const token = getToken()
    const formData = new FormData()
    formData.append('file', file)
    formData.append('subject_id', subjectId)
    return fetch(`${API_URL}/api/pyqs/upload`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: formData
    }).then(r => r.json())
  }
}

// ── ATTEMPTS ──────────────────────────────────────────────
export const attempts = {
  getAll: (params) => {
    const q = new URLSearchParams(params).toString()
    return apiFetch(`/api/attempts?${q}`)
  },
  submitVoiceText: (data) => apiFetch('/api/attempts/voice-text', {
    method: 'POST',
    body: JSON.stringify(data)
  }),
  submitUpload: (imageFile, data) => {
    const token = getToken()
    const formData = new FormData()
    formData.append('image', imageFile)
    Object.entries(data).forEach(([k, v]) => formData.append(k, v))
    return fetch(`${API_URL}/api/attempts/upload`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: formData
    }).then(r => r.json())
  }
}

// ── MODEL PAPERS ──────────────────────────────────────────
export const papers = {
  getAll:      (subjectId) => apiFetch(`/api/papers?subject_id=${subjectId}`),
  generate:    (body)      => apiFetch('/api/papers/generate', { method: 'POST', body: JSON.stringify(body) }),
  updateScore: (id, body)  => apiFetch(`/api/papers/${id}/score`, { method: 'PATCH', body: JSON.stringify(body) })
}

// ── AI ────────────────────────────────────────────────────
export const ai = {
  parseSyllabus: (body) => apiFetch('/api/ai/parse-syllabus', { method: 'POST', body: JSON.stringify(body) }),
  generateQuiz:  (body) => apiFetch('/api/ai/quiz', { method: 'POST', body: JSON.stringify(body) })
}

// ── NOTES ─────────────────────────────────────────────────
export const notes = {
  getAll:           (subjectId) => apiFetch(`/api/notes?subject_id=${subjectId}`),
  getInsights:      (topicId)   => apiFetch(`/api/notes/insights?topic_id=${topicId}`),
  generateInsights: (body)      => apiFetch('/api/notes/generate-insights', { method: 'POST', body: JSON.stringify(body) }),
  delete:           (id)        => apiFetch(`/api/notes/${id}`, { method: 'DELETE' }),
  upload: (subjectId, file) => {
    const token = getToken()
    const formData = new FormData()
    formData.append('file', file)
    formData.append('subject_id', subjectId)
    return fetch(`${API_URL}/api/notes/upload`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: formData
    }).then(r => r.json())
  }
}