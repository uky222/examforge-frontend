# ============================================================
# ExamForge — Create all frontend files at once
# Run this from: examforge-prod\frontend
# Usage: powershell -ExecutionPolicy Bypass -File setup-frontend.ps1
# ============================================================

Write-Host "Creating ExamForge frontend file structure..." -ForegroundColor Cyan

# Create directories
New-Item -ItemType Directory -Force -Path "lib"                       | Out-Null
New-Item -ItemType Directory -Force -Path "context"                   | Out-Null
New-Item -ItemType Directory -Force -Path "components\layout"         | Out-Null
New-Item -ItemType Directory -Force -Path "app\login"                 | Out-Null
New-Item -ItemType Directory -Force -Path "app\signup"                | Out-Null
New-Item -ItemType Directory -Force -Path "app\dashboard"             | Out-Null

Write-Host "Directories created." -ForegroundColor Green

# ── lib/supabase.js ────────────────────────────────────────
Set-Content -Path "lib\supabase.js" -Value @'
import { createClient } from '@supabase/supabase-js'

const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL
const supabaseAnonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY

export const supabase = createClient(supabaseUrl, supabaseAnonKey)
'@
Write-Host "Created: lib\supabase.js" -ForegroundColor Green

# ── lib/api.js ─────────────────────────────────────────────
Set-Content -Path "lib\api.js" -Value @'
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
  const data = await res.json()
  if (!res.ok) throw new Error(data.error || 'Something went wrong')
  return data
}

export const auth = {
  signup: (body) => apiFetch('/api/auth/signup', { method: 'POST', body: JSON.stringify(body) }),
  login:  (body) => apiFetch('/api/auth/login',  { method: 'POST', body: JSON.stringify(body) }),
  logout: ()     => apiFetch('/api/auth/logout',  { method: 'POST' })
}

export const subjects = {
  getAll:  ()          => apiFetch('/api/subjects'),
  create:  (body)      => apiFetch('/api/subjects', { method: 'POST', body: JSON.stringify(body) }),
  update:  (id, body)  => apiFetch(`/api/subjects/${id}`, { method: 'PATCH', body: JSON.stringify(body) }),
  delete:  (id)        => apiFetch(`/api/subjects/${id}`, { method: 'DELETE' })
}

export const topics = {
  getAll:       (subjectId) => apiFetch(`/api/topics?subject_id=${subjectId}`),
  updateStatus: (id, status) => apiFetch(`/api/topics/${id}/status`, { method: 'PATCH', body: JSON.stringify({ status }) })
}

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

export const attempts = {
  getAll: (params) => { const q = new URLSearchParams(params).toString(); return apiFetch(`/api/attempts?${q}`) },
  submitVoice: (audioBlob, data) => {
    const token = getToken()
    const formData = new FormData()
    formData.append('audio', audioBlob, 'recording.webm')
    Object.entries(data).forEach(([k, v]) => formData.append(k, v))
    return fetch(`${API_URL}/api/attempts/voice`, { method: 'POST', headers: { Authorization: `Bearer ${token}` }, body: formData }).then(r => r.json())
  },
  submitUpload: (imageFile, data) => {
    const token = getToken()
    const formData = new FormData()
    formData.append('image', imageFile)
    Object.entries(data).forEach(([k, v]) => formData.append(k, v))
    return fetch(`${API_URL}/api/attempts/upload`, { method: 'POST', headers: { Authorization: `Bearer ${token}` }, body: formData }).then(r => r.json())
  }
}

export const papers = {
  getAll:      (subjectId) => apiFetch(`/api/papers?subject_id=${subjectId}`),
  generate:    (body)      => apiFetch('/api/papers/generate', { method: 'POST', body: JSON.stringify(body) }),
  updateScore: (id, body)  => apiFetch(`/api/papers/${id}/score`, { method: 'PATCH', body: JSON.stringify(body) })
}

export const ai = {
  parseSyllabus: (body) => apiFetch('/api/ai/parse-syllabus', { method: 'POST', body: JSON.stringify(body) }),
  generateQuiz:  (body) => apiFetch('/api/ai/quiz', { method: 'POST', body: JSON.stringify(body) })
}
'@
Write-Host "Created: lib\api.js" -ForegroundColor Green

# ── context/AuthContext.jsx ────────────────────────────────
Set-Content -Path "context\AuthContext.jsx" -Value @'
'use client'
import { createContext, useContext, useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { auth } from '@/lib/api'

const AuthContext = createContext({})

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null)
  const [loading, setLoading] = useState(true)
  const router = useRouter()

  useEffect(() => {
    const stored = localStorage.getItem('examforge_user')
    if (stored) setUser(JSON.parse(stored))
    setLoading(false)
  }, [])

  const login = async (email, password) => {
    const data = await auth.login({ email, password })
    localStorage.setItem('examforge_token', data.token)
    localStorage.setItem('examforge_user', JSON.stringify(data.user))
    setUser(data.user)
    router.push('/dashboard')
  }

  const signup = async (email, password, full_name) => {
    await auth.signup({ email, password, full_name })
    await login(email, password)
  }

  const logout = () => {
    localStorage.removeItem('examforge_token')
    localStorage.removeItem('examforge_user')
    setUser(null)
    router.push('/login')
  }

  return (
    <AuthContext.Provider value={{ user, loading, login, signup, logout }}>
      {children}
    </AuthContext.Provider>
  )
}

export const useAuth = () => useContext(AuthContext)
'@
Write-Host "Created: context\AuthContext.jsx" -ForegroundColor Green

# ── app/layout.jsx ─────────────────────────────────────────
Set-Content -Path "app\layout.jsx" -Value @'
import { Fraunces, DM_Sans } from 'next/font/google'
import { AuthProvider } from '@/context/AuthContext'
import './globals.css'

const fraunces = Fraunces({ subsets: ['latin'], variable: '--font-fraunces', display: 'swap' })
const dmSans = DM_Sans({ subsets: ['latin'], variable: '--font-dm-sans', display: 'swap' })

export const metadata = { title: 'ExamForge', description: 'AI-powered exam prep' }

export default function RootLayout({ children }) {
  return (
    <html lang="en">
      <body className={`${fraunces.variable} ${dmSans.variable}`}>
        <AuthProvider>{children}</AuthProvider>
      </body>
    </html>
  )
}
'@
Write-Host "Created: app\layout.jsx" -ForegroundColor Green

# ── app/globals.css ────────────────────────────────────────
Set-Content -Path "app\globals.css" -Value @'
@tailwind base;
@tailwind components;
@tailwind utilities;

:root {
  --bg: #F7F6F2;
  --surface: #FFFFFF;
  --border: #E8E7E0;
  --border-dark: #D4D2C9;
  --text: #1C1B18;
  --text-2: #6B6A63;
  --text-3: #9E9D96;
  --accent: #2A4FD4;
  --accent-soft: #EEF1FC;
  --red: #D94F3D;
  --red-soft: #FDF0EE;
  --amber: #C97B2A;
  --amber-soft: #FDF4E8;
  --green: #2D7A4F;
  --green-soft: #EDF7F2;
  --sidebar-w: 228px;
  --font-serif: var(--font-fraunces), serif;
  --font-sans: var(--font-dm-sans), sans-serif;
}

* { box-sizing: border-box; margin: 0; padding: 0; }

body {
  font-family: var(--font-sans);
  background: var(--bg);
  color: var(--text);
  font-size: 14px;
  line-height: 1.6;
}

::-webkit-scrollbar { width: 4px; }
::-webkit-scrollbar-track { background: transparent; }
::-webkit-scrollbar-thumb { background: var(--border-dark); border-radius: 100px; }
'@
Write-Host "Created: app\globals.css" -ForegroundColor Green

# ── app/page.jsx ───────────────────────────────────────────
Set-Content -Path "app\page.jsx" -Value @'
'use client'
import { useEffect } from 'react'
import { useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'

export default function HomePage() {
  const { user, loading } = useAuth()
  const router = useRouter()
  useEffect(() => {
    if (!loading) router.replace(user ? '/dashboard' : '/login')
  }, [user, loading])
  return null
}
'@
Write-Host "Created: app\page.jsx" -ForegroundColor Green

# ── app/login/page.jsx ─────────────────────────────────────
Set-Content -Path "app\login\page.jsx" -Value @'
'use client'
import { useState } from 'react'
import { useAuth } from '@/context/AuthContext'
import Link from 'next/link'

export default function LoginPage() {
  const { login } = useAuth()
  const [form, setForm] = useState({ email: '', password: '' })
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')

  const handleSubmit = async (e) => {
    e.preventDefault()
    setLoading(true)
    setError('')
    try { await login(form.email, form.password) }
    catch (err) { setError(err.message) }
    finally { setLoading(false) }
  }

  return (
    <div style={{ minHeight: '100vh', background: 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
      <div style={{ width: '100%', maxWidth: 400 }}>
        <div style={{ textAlign: 'center', marginBottom: 32 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 28, fontWeight: 400, letterSpacing: '-0.5px' }}>
            Exam<span style={{ color: 'var(--accent)' }}>Forge</span>
          </div>
          <div style={{ fontSize: 13.5, color: 'var(--text-2)', marginTop: 6 }}>Paste your syllabus. Walk into the exam confident.</div>
        </div>
        <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 14, padding: 28 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 400, marginBottom: 20 }}>Welcome back</div>
          {error && <div style={{ background: 'var(--red-soft)', border: '1px solid #F5C9C4', borderRadius: 8, padding: '10px 14px', fontSize: 13, color: 'var(--red)', marginBottom: 16 }}>{error}</div>}
          <form onSubmit={handleSubmit}>
            <div style={{ marginBottom: 16 }}>
              <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>Email</label>
              <input type="email" required value={form.email} onChange={e => setForm({ ...form, email: e.target.value })}
                style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none' }}
                placeholder="you@college.edu" />
            </div>
            <div style={{ marginBottom: 24 }}>
              <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>Password</label>
              <input type="password" required value={form.password} onChange={e => setForm({ ...form, password: e.target.value })}
                style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none' }}
                placeholder="••••••••" />
            </div>
            <button type="submit" disabled={loading}
              style={{ width: '100%', padding: 13, background: loading ? 'var(--text-3)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 10, fontFamily: 'var(--font-sans)', fontSize: 14, fontWeight: 500, cursor: loading ? 'not-allowed' : 'pointer' }}>
              {loading ? 'Signing in…' : 'Sign in'}
            </button>
          </form>
        </div>
        <div style={{ textAlign: 'center', marginTop: 16, fontSize: 13, color: 'var(--text-3)' }}>
          No account? <Link href="/signup" style={{ color: 'var(--accent)', textDecoration: 'none', fontWeight: 500 }}>Sign up free</Link>
        </div>
      </div>
    </div>
  )
}
'@
Write-Host "Created: app\login\page.jsx" -ForegroundColor Green

# ── app/signup/page.jsx ────────────────────────────────────
Set-Content -Path "app\signup\page.jsx" -Value @'
'use client'
import { useState } from 'react'
import { useAuth } from '@/context/AuthContext'
import Link from 'next/link'

export default function SignupPage() {
  const { signup } = useAuth()
  const [form, setForm] = useState({ full_name: '', email: '', password: '' })
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')

  const handleSubmit = async (e) => {
    e.preventDefault()
    if (form.password.length < 6) return setError('Password must be at least 6 characters')
    setLoading(true)
    setError('')
    try { await signup(form.email, form.password, form.full_name) }
    catch (err) { setError(err.message) }
    finally { setLoading(false) }
  }

  return (
    <div style={{ minHeight: '100vh', background: 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
      <div style={{ width: '100%', maxWidth: 400 }}>
        <div style={{ textAlign: 'center', marginBottom: 32 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 28, fontWeight: 400, letterSpacing: '-0.5px' }}>
            Exam<span style={{ color: 'var(--accent)' }}>Forge</span>
          </div>
          <div style={{ fontSize: 13.5, color: 'var(--text-2)', marginTop: 6 }}>Your AI-powered exam weapon starts here.</div>
        </div>
        <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 14, padding: 28 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 400, marginBottom: 20 }}>Create your account</div>
          {error && <div style={{ background: 'var(--red-soft)', border: '1px solid #F5C9C4', borderRadius: 8, padding: '10px 14px', fontSize: 13, color: 'var(--red)', marginBottom: 16 }}>{error}</div>}
          <form onSubmit={handleSubmit}>
            {[['full_name','text','Full name','Chawan Prakash'],['email','email','Email','you@college.edu'],['password','password','Password','Min. 6 characters']].map(([key, type, label, placeholder]) => (
              <div key={key} style={{ marginBottom: key === 'password' ? 24 : 16 }}>
                <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>{label}</label>
                <input type={type} required value={form[key]} onChange={e => setForm({ ...form, [key]: e.target.value })}
                  style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none' }}
                  placeholder={placeholder} />
              </div>
            ))}
            <button type="submit" disabled={loading}
              style={{ width: '100%', padding: 13, background: loading ? 'var(--text-3)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 10, fontFamily: 'var(--font-sans)', fontSize: 14, fontWeight: 500, cursor: loading ? 'not-allowed' : 'pointer' }}>
              {loading ? 'Creating account…' : 'Create account'}
            </button>
          </form>
        </div>
        <div style={{ textAlign: 'center', marginTop: 16, fontSize: 13, color: 'var(--text-3)' }}>
          Already have an account? <Link href="/login" style={{ color: 'var(--accent)', textDecoration: 'none', fontWeight: 500 }}>Sign in</Link>
        </div>
      </div>
    </div>
  )
}
'@
Write-Host "Created: app\signup\page.jsx" -ForegroundColor Green

# ── components/layout/Sidebar.jsx ─────────────────────────
Set-Content -Path "components\layout\Sidebar.jsx" -Value @'
'use client'
import Link from 'next/link'
import { usePathname } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'

const nav = [
  { section: 'Main', items: [
    { href: '/dashboard', label: 'Dashboard' },
    { href: '/topics',    label: 'Topics' },
    { href: '/queue',     label: "Today's Queue" },
    { href: '/papers',    label: 'Model Papers' }
  ]},
  { section: 'Track', items: [
    { href: '/progress',    label: 'Progress' },
    { href: '/pyq-tracker', label: 'PYQ Tracker' }
  ]}
]

export default function Sidebar() {
  const pathname = usePathname()
  const { user, logout } = useAuth()
  const initials = user?.full_name?.split(' ').map(n => n[0]).join('').toUpperCase().slice(0, 2) || 'EF'

  return (
    <aside style={{ width: 'var(--sidebar-w)', minHeight: '100vh', background: 'var(--surface)', borderRight: '1px solid var(--border)', display: 'flex', flexDirection: 'column', padding: '24px 0', position: 'fixed', top: 0, left: 0, zIndex: 100 }}>
      <div style={{ padding: '0 20px 24px', borderBottom: '1px solid var(--border)', marginBottom: 16 }}>
        <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 500, letterSpacing: '-0.3px' }}>
          Exam<span style={{ color: 'var(--accent)' }}>Forge</span>
        </div>
      </div>

      {nav.map(s => (
        <div key={s.section} style={{ padding: '0 12px', marginBottom: 8 }}>
          <div style={{ fontSize: 10, fontWeight: 500, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', padding: '0 8px', marginBottom: 4 }}>{s.section}</div>
          {s.items.map(item => {
            const active = pathname === item.href || pathname.startsWith(item.href + '/')
            return (
              <Link key={item.href} href={item.href} style={{ display: 'flex', alignItems: 'center', gap: 9, padding: 8, borderRadius: 7, textDecoration: 'none', fontSize: 13.5, fontWeight: active ? 500 : 400, color: active ? 'var(--accent)' : 'var(--text-2)', background: active ? 'var(--accent-soft)' : 'transparent', marginBottom: 2 }}>
                {item.label}
              </Link>
            )
          })}
        </div>
      ))}

      <div style={{ marginTop: 'auto', padding: '16px 12px 0', borderTop: '1px solid var(--border)' }}>
        <div onClick={logout} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: 8, borderRadius: 7, cursor: 'pointer' }}>
          <div style={{ width: 28, height: 28, borderRadius: '50%', background: 'var(--accent)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 11, fontWeight: 500, color: 'white' }}>{initials}</div>
          <div>
            <div style={{ fontSize: 13, fontWeight: 500, color: 'var(--text)' }}>{user?.full_name || 'Student'}</div>
            <div style={{ fontSize: 11, color: 'var(--text-3)' }}>Click to logout</div>
          </div>
        </div>
      </div>
    </aside>
  )
}
'@
Write-Host "Created: components\layout\Sidebar.jsx" -ForegroundColor Green

# ── app/dashboard/page.jsx ─────────────────────────────────
Set-Content -Path "app\dashboard\page.jsx" -Value @'
'use client'
import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'
import { subjects as subjectsApi } from '@/lib/api'
import Sidebar from '@/components/layout/Sidebar'
import Link from 'next/link'

export default function DashboardPage() {
  const { user, loading } = useAuth()
  const router = useRouter()
  const [subjects, setSubjects] = useState([])
  const [fetching, setFetching] = useState(true)
  const [showModal, setShowModal] = useState(false)

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  useEffect(() => {
    if (user) {
      subjectsApi.getAll().then(setSubjects).catch(console.error).finally(() => setFetching(false))
    }
  }, [user])

  if (loading || !user) return null

  const totalTopics = subjects.reduce((a, s) => a + (s.topics?.length || 0), 0)
  const doneTopics  = subjects.reduce((a, s) => a + (s.topics?.filter(t => t.status === 'done').length || 0), 0)
  const totalPyqs   = subjects.reduce((a, s) => a + (s.pyqs?.length || 0), 0)
  const overallPct  = totalTopics > 0 ? Math.round((doneTopics / totalTopics) * 100) : 0
  const nearest     = subjects.filter(s => s.exam_date).sort((a, b) => new Date(a.exam_date) - new Date(b.exam_date))[0]
  const daysLeft    = nearest ? Math.ceil((new Date(nearest.exam_date) - new Date()) / 86400000) : null
  const hour = new Date().getHours()
  const greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening'
  const firstName = user.full_name?.split(' ')[0] || 'Student'

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <main style={{ marginLeft: 'var(--sidebar-w)', flex: 1, padding: '36px 40px', background: 'var(--bg)' }}>

        <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 28 }}>
          <div>
            <div style={{ fontFamily: 'var(--font-serif)', fontSize: 28, fontWeight: 400, letterSpacing: '-0.4px' }}>
              {greeting}, <em style={{ fontStyle: 'italic', color: 'var(--accent)' }}>{firstName}</em>
            </div>
            <div style={{ fontSize: 13.5, color: 'var(--text-2)', marginTop: 4 }}>
              {subjects.length === 0 ? 'Add your first subject to get started.' : `${subjects.length} subject${subjects.length > 1 ? 's' : ''} in prep${daysLeft ? `. Nearest exam in ${daysLeft} days.` : '.'}`}
            </div>
          </div>
          <button onClick={() => setShowModal(true)}
            style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '8px 16px', background: 'var(--text)', color: 'white', border: 'none', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: 'pointer' }}>
            + Add Subject
          </button>
        </div>

        {subjects.length > 0 && (
          <div style={{ background: 'var(--text)', borderRadius: 12, padding: '18px 24px', display: 'flex', alignItems: 'center', gap: 28, marginBottom: 28 }}>
            {daysLeft !== null && <>
              <div>
                <div style={{ fontSize: 11, textTransform: 'uppercase', letterSpacing: '0.06em', color: 'rgba(255,255,255,0.45)', marginBottom: 2 }}>Exam in</div>
                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 26, color: 'white', lineHeight: 1 }}>{daysLeft} <span style={{ fontSize: 13, opacity: 0.6 }}>days</span></div>
              </div>
              <div style={{ width: 1, height: 36, background: 'rgba(255,255,255,0.12)' }} />
            </>}
            <div>
              <div style={{ fontSize: 11, textTransform: 'uppercase', letterSpacing: '0.06em', color: 'rgba(255,255,255,0.45)', marginBottom: 2 }}>Topics left</div>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 26, color: 'white', lineHeight: 1 }}>{totalTopics - doneTopics} <span style={{ fontSize: 13, opacity: 0.6 }}>remaining</span></div>
            </div>
            <div style={{ width: 1, height: 36, background: 'rgba(255,255,255,0.12)' }} />
            <div>
              <div style={{ fontSize: 11, textTransform: 'uppercase', letterSpacing: '0.06em', color: 'rgba(255,255,255,0.45)', marginBottom: 2 }}>PYQs loaded</div>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 26, color: 'white', lineHeight: 1 }}>{totalPyqs} <span style={{ fontSize: 13, opacity: 0.6 }}>questions</span></div>
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 6 }}>
                <span style={{ fontSize: 11.5, color: 'rgba(255,255,255,0.55)' }}>Overall readiness</span>
                <strong style={{ fontSize: 11.5, color: 'rgba(255,255,255,0.85)' }}>{overallPct}%</strong>
              </div>
              <div style={{ height: 4, background: 'rgba(255,255,255,0.12)', borderRadius: 100, overflow: 'hidden' }}>
                <div style={{ height: '100%', background: 'white', borderRadius: 100, width: `${overallPct}%` }} />
              </div>
            </div>
          </div>
        )}

        <div style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400, marginBottom: 14 }}>Subjects</div>

        {fetching ? (
          <div style={{ color: 'var(--text-3)', fontSize: 13 }}>Loading…</div>
        ) : (
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(280px, 1fr))', gap: 14 }}>
            {subjects.map(s => {
              const done = s.topics?.filter(t => t.status === 'done').length || 0
              const total = s.topics?.length || 0
              const pct = total > 0 ? Math.round((done / total) * 100) : 0
              const dl = s.exam_date ? Math.ceil((new Date(s.exam_date) - new Date()) / 86400000) : null
              const urg = dl !== null ? (dl <= 7 ? 'red' : dl <= 14 ? 'amber' : 'green') : 'accent'
              return (
                <Link key={s.id} href={`/subjects/${s.id}`} style={{ textDecoration: 'none' }}>
                  <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderTop: `2px solid var(--${s.color || 'accent'})`, borderRadius: 12, padding: 20, cursor: 'pointer' }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 14 }}>
                      <div style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400 }}>{s.name}</div>
                      {dl !== null && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '3px 8px', borderRadius: 100, background: `var(--${urg}-soft)`, color: `var(--${urg})` }}>{dl}d left</span>}
                    </div>
                    <div style={{ display: 'flex', gap: 16, marginBottom: 12 }}>
                      {[['Total', total], ['Done', done], ['Left', total - done]].map(([l, v]) => (
                        <div key={l}>
                          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 300, lineHeight: 1 }}>{v}</div>
                          <div style={{ fontSize: 10.5, color: 'var(--text-3)', marginTop: 2 }}>Topics {l.toLowerCase()}</div>
                        </div>
                      ))}
                    </div>
                    <div style={{ height: 3, background: 'var(--bg)', borderRadius: 100, overflow: 'hidden', marginBottom: 10 }}>
                      <div style={{ height: '100%', borderRadius: 100, background: `var(--${s.color || 'accent'})`, width: `${pct}%` }} />
                    </div>
                    <div style={{ fontSize: 11.5, color: 'var(--text-3)' }}>
                      <strong style={{ color: 'var(--text-2)' }}>{done}/{total}</strong> topics done{s.pyqs?.length > 0 && ` · ${s.pyqs.length} PYQs`}
                    </div>
                  </div>
                </Link>
              )
            })}
            <div onClick={() => setShowModal(true)} style={{ border: '1px dashed var(--border-dark)', borderRadius: 12, minHeight: 160, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8, color: 'var(--text-3)', cursor: 'pointer', fontSize: 13.5 }}>
              + Add new subject
            </div>
          </div>
        )}

        {!fetching && subjects.length === 0 && (
          <div style={{ textAlign: 'center', padding: '60px 40px', color: 'var(--text-3)' }}>
            <div style={{ fontSize: 40, marginBottom: 12 }}>📚</div>
            <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, color: 'var(--text)', marginBottom: 8 }}>No subjects yet</div>
            <div style={{ fontSize: 13, marginBottom: 20 }}>Add your first subject and paste your syllabus to get started.</div>
            <button onClick={() => setShowModal(true)} style={{ padding: '10px 20px', background: 'var(--text)', color: 'white', border: 'none', borderRadius: 8, cursor: 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500 }}>
              + Add Subject
            </button>
          </div>
        )}

      </main>

      {showModal && <AddModal onClose={() => setShowModal(false)} onCreated={s => { setSubjects(p => [...p, s]); setShowModal(false) }} />}
    </div>
  )
}

function AddModal({ onClose, onCreated }) {
  const [form, setForm] = useState({ name: '', exam_date: '', color: 'blue' })
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')

  const handleSubmit = async (e) => {
    e.preventDefault()
    setLoading(true)
    try { onCreated(await subjectsApi.create(form)) }
    catch (err) { setError(err.message) }
    finally { setLoading(false) }
  }

  return (
    <div style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.4)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 200 }}>
      <div style={{ background: 'var(--surface)', borderRadius: 14, padding: 28, width: '100%', maxWidth: 440 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 20 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18 }}>Add subject</div>
          <button onClick={onClose} style={{ background: 'none', border: 'none', fontSize: 18, cursor: 'pointer', color: 'var(--text-3)' }}>✕</button>
        </div>
        {error && <div style={{ background: 'var(--red-soft)', borderRadius: 8, padding: '10px 14px', fontSize: 13, color: 'var(--red)', marginBottom: 16 }}>{error}</div>}
        <form onSubmit={handleSubmit}>
          <div style={{ marginBottom: 16 }}>
            <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>Subject name</label>
            <input required value={form.name} onChange={e => setForm({ ...form, name: e.target.value })}
              style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none' }}
              placeholder="e.g. Operating Systems" />
          </div>
          <div style={{ marginBottom: 16 }}>
            <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>Exam date <span style={{ fontWeight: 400, color: 'var(--text-3)' }}>(optional)</span></label>
            <input type="date" value={form.exam_date} onChange={e => setForm({ ...form, exam_date: e.target.value })}
              style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none' }} />
          </div>
          <div style={{ marginBottom: 24 }}>
            <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 8 }}>Color</label>
            <div style={{ display: 'flex', gap: 8 }}>
              {['blue','red','green','amber'].map(c => (
                <div key={c} onClick={() => setForm({ ...form, color: c })}
                  style={{ width: 28, height: 28, borderRadius: '50%', background: `var(--${c})`, cursor: 'pointer', border: form.color === c ? '3px solid var(--text)' : '3px solid transparent' }} />
              ))}
            </div>
          </div>
          <div style={{ display: 'flex', gap: 10 }}>
            <button type="button" onClick={onClose} style={{ flex: 1, padding: 11, border: '1px solid var(--border)', borderRadius: 9, background: 'white', cursor: 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13 }}>Cancel</button>
            <button type="submit" disabled={loading} style={{ flex: 1, padding: 11, background: loading ? 'var(--text-3)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 9, cursor: loading ? 'not-allowed' : 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500 }}>
              {loading ? 'Creating…' : 'Add subject'}
            </button>
          </div>
        </form>
      </div>
    </div>
  )
}
'@
Write-Host "Created: app\dashboard\page.jsx" -ForegroundColor Green

Write-Host ""
Write-Host "All frontend files created!" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Create .env.local and fill in your Supabase anon key + API URL" -ForegroundColor White
Write-Host "2. Run: npm run dev" -ForegroundColor White
Write-Host "3. Open: http://localhost:3000" -ForegroundColor White
