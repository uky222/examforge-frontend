# ============================================================
# ExamForge — Create all remaining frontend pages
# Run this from: examforge-prod\frontend
# Usage: powershell -ExecutionPolicy Bypass -File setup-pages.ps1
# ============================================================

Write-Host "Creating all remaining ExamForge pages..." -ForegroundColor Cyan

# Create directories
New-Item -ItemType Directory -Force -Path "app\subjects\[id]"     | Out-Null
New-Item -ItemType Directory -Force -Path "app\progress"          | Out-Null
New-Item -ItemType Directory -Force -Path "app\pyq-tracker"       | Out-Null
New-Item -ItemType Directory -Force -Path "app\answer\[id]"       | Out-Null
New-Item -ItemType Directory -Force -Path "app\papers"            | Out-Null
New-Item -ItemType Directory -Force -Path "components\topics"     | Out-Null
New-Item -ItemType Directory -Force -Path "components\progress"   | Out-Null
New-Item -ItemType Directory -Force -Path "components\pyq"        | Out-Null
New-Item -ItemType Directory -Force -Path "components\answer"     | Out-Null
New-Item -ItemType Directory -Force -Path "components\papers"     | Out-Null

Write-Host "Directories created." -ForegroundColor Green

# ── app/subjects/[id]/page.jsx ─────────────────────────────
Set-Content -Path "app\subjects\[id]\page.jsx" -Value @'
'use client'
import { useEffect, useState } from 'react'
import { useParams, useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'
import { topics as topicsApi, pyqs as pyqsApi, ai } from '@/lib/api'
import Sidebar from '@/components/layout/Sidebar'
import Link from 'next/link'

export default function SubjectPage() {
  const { id } = useParams()
  const { user, loading } = useAuth()
  const router = useRouter()
  const [topics, setTopics] = useState([])
  const [pyqs, setPyqs] = useState([])
  const [activeTopic, setActiveTopic] = useState(null)
  const [fetching, setFetching] = useState(true)
  const [syllabusText, setSyllabusText] = useState('')
  const [parsing, setParsing] = useState(false)
  const [uploading, setUploading] = useState(false)
  const [showSyllabusBox, setShowSyllabusBox] = useState(false)

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  useEffect(() => {
    if (user && id) {
      Promise.all([
        topicsApi.getAll(id),
        pyqsApi.getAll(id)
      ]).then(([t, p]) => {
        setTopics(t)
        setPyqs(p)
        if (t.length > 0) setActiveTopic(t[0])
      }).catch(console.error).finally(() => setFetching(false))
    }
  }, [user, id])

  if (loading || !user) return null

  const units = [...new Set(topics.map(t => t.unit))].filter(Boolean)
  const topicsByUnit = units.reduce((acc, unit) => {
    acc[unit] = topics.filter(t => t.unit === unit)
    return acc
  }, {})
  if (!topicsByUnit['Uncategorized']) {
    const uncat = topics.filter(t => !t.unit)
    if (uncat.length > 0) topicsByUnit['Uncategorized'] = uncat
  }

  const done = topics.filter(t => t.status === 'done').length
  const pct  = topics.length > 0 ? Math.round((done / topics.length) * 100) : 0

  const activePyqs = activeTopic
    ? pyqs.filter(p => p.topic_id === activeTopic.id)
    : []

  const handleParseSyllabus = async () => {
    if (!syllabusText.trim()) return
    setParsing(true)
    try {
      const result = await ai.parseSyllabus({ subject_id: id, syllabus_text: syllabusText })
      const fresh = await topicsApi.getAll(id)
      setTopics(fresh)
      if (fresh.length > 0) setActiveTopic(fresh[0])
      setShowSyllabusBox(false)
      setSyllabusText('')
      alert(`${result.topics_created} topics extracted successfully!`)
    } catch (err) {
      alert('Error: ' + err.message)
    } finally {
      setParsing(false)
    }
  }

  const handleStatusToggle = async (topic) => {
    const next = topic.status === 'done' ? 'not_started' : 'done'
    try {
      await topicsApi.updateStatus(topic.id, next)
      setTopics(prev => prev.map(t => t.id === topic.id ? { ...t, status: next } : t))
      if (activeTopic?.id === topic.id) setActiveTopic(prev => ({ ...prev, status: next }))
    } catch (err) {
      alert('Error: ' + err.message)
    }
  }

  const handlePyqUpload = async (e) => {
    const file = e.target.files[0]
    if (!file) return
    setUploading(true)
    try {
      const result = await pyqsApi.upload(id, file)
      const fresh = await pyqsApi.getAll(id)
      setPyqs(fresh)
      alert(`${result.inserted} PYQs extracted!`)
    } catch (err) {
      alert('Error: ' + err.message)
    } finally {
      setUploading(false)
    }
  }

  const weightageColor = (w) => w === 'high' ? 'var(--red)' : w === 'medium' ? 'var(--amber)' : 'var(--text-3)'
  const weightageText  = (w) => w === 'high' ? 'HIGH' : w === 'medium' ? 'MED' : 'LOW'

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column' }}>

        {/* Topbar */}
        <div style={{ background: 'var(--surface)', borderBottom: '1px solid var(--border)', padding: '0 32px', height: 52, display: 'flex', alignItems: 'center', gap: 16, position: 'sticky', top: 0, zIndex: 10 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, color: 'var(--text-3)' }}>
            <Link href="/dashboard" style={{ color: 'var(--text-3)', textDecoration: 'none' }}>Dashboard</Link>
            <span>›</span>
            <span style={{ color: 'var(--text)', fontWeight: 500 }}>Topics</span>
          </div>
          <div style={{ marginLeft: 'auto', display: 'flex', gap: 10 }}>
            <button onClick={() => setShowSyllabusBox(!showSyllabusBox)}
              style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '6px 12px', border: '1px solid var(--border)', borderRadius: 7, background: 'white', fontFamily: 'var(--font-sans)', fontSize: 12.5, color: 'var(--text-2)', cursor: 'pointer' }}>
              📋 Parse Syllabus
            </button>
            <label style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '6px 12px', border: '1px solid var(--border)', borderRadius: 7, background: 'white', fontFamily: 'var(--font-sans)', fontSize: 12.5, color: 'var(--text-2)', cursor: 'pointer' }}>
              {uploading ? 'Uploading…' : '📄 Upload PYQs'}
              <input type="file" accept=".pdf" style={{ display: 'none' }} onChange={handlePyqUpload} />
            </label>
          </div>
        </div>

        {/* Syllabus input box */}
        {showSyllabusBox && (
          <div style={{ background: 'var(--accent-soft)', borderBottom: '1px solid var(--border)', padding: '16px 32px', display: 'flex', gap: 12, alignItems: 'flex-start' }}>
            <textarea
              value={syllabusText}
              onChange={e => setSyllabusText(e.target.value)}
              placeholder="Paste your syllabus text here... AI will extract all topics automatically."
              style={{ flex: 1, minHeight: 80, padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, outline: 'none', resize: 'vertical' }}
            />
            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              <button onClick={handleParseSyllabus} disabled={parsing}
                style={{ padding: '8px 16px', background: parsing ? 'var(--text-3)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: parsing ? 'not-allowed' : 'pointer', whiteSpace: 'nowrap' }}>
                {parsing ? 'Extracting…' : '✨ Extract Topics'}
              </button>
              <button onClick={() => setShowSyllabusBox(false)}
                style={{ padding: '8px 16px', border: '1px solid var(--border)', borderRadius: 8, background: 'white', fontFamily: 'var(--font-sans)', fontSize: 13, cursor: 'pointer' }}>
                Cancel
              </button>
            </div>
          </div>
        )}

        <div style={{ display: 'flex', flex: 1, overflow: 'hidden' }}>

          {/* Topic list panel */}
          <div style={{ width: 300, background: 'var(--surface)', borderRight: '1px solid var(--border)', overflowY: 'auto', flexShrink: 0 }}>
            <div style={{ padding: '20px 20px 14px', borderBottom: '1px solid var(--border)', position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 5 }}>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 17, fontWeight: 400, marginBottom: 10 }}>Topics</div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <div style={{ flex: 1, height: 3, background: 'var(--bg)', borderRadius: 100, overflow: 'hidden' }}>
                  <div style={{ height: '100%', background: 'var(--accent)', borderRadius: 100, width: `${pct}%` }} />
                </div>
                <span style={{ fontSize: 11.5, fontWeight: 500, color: 'var(--text-2)' }}>{pct}%</span>
              </div>
            </div>

            {fetching ? (
              <div style={{ padding: 20, fontSize: 13, color: 'var(--text-3)' }}>Loading topics…</div>
            ) : topics.length === 0 ? (
              <div style={{ padding: 20, fontSize: 13, color: 'var(--text-3)', textAlign: 'center' }}>
                <div style={{ marginBottom: 8 }}>No topics yet.</div>
                <div>Click "Parse Syllabus" above to extract topics automatically.</div>
              </div>
            ) : (
              Object.entries(topicsByUnit).map(([unit, unitTopics]) => (
                <div key={unit}>
                  <div style={{ fontSize: 10, fontWeight: 500, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', padding: '12px 20px 4px' }}>{unit}</div>
                  {unitTopics.map(topic => (
                    <div key={topic.id} onClick={() => setActiveTopic(topic)}
                      style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '9px 20px', cursor: 'pointer', background: activeTopic?.id === topic.id ? 'var(--accent-soft)' : 'transparent', borderLeft: activeTopic?.id === topic.id ? '2px solid var(--accent)' : '2px solid transparent' }}>
                      <div onClick={e => { e.stopPropagation(); handleStatusToggle(topic) }}
                        style={{ width: 16, height: 16, borderRadius: '50%', border: `1.5px solid ${topic.status === 'done' ? 'var(--green)' : 'var(--border-dark)'}`, background: topic.status === 'done' ? 'var(--green)' : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0, cursor: 'pointer' }}>
                        {topic.status === 'done' && <svg width="8" height="8" fill="none" viewBox="0 0 24 24" stroke="white" strokeWidth="3"><path d="M20 6L9 17l-5-5"/></svg>}
                      </div>
                      <div style={{ flex: 1, fontSize: 13, color: activeTopic?.id === topic.id ? 'var(--accent)' : 'var(--text)', fontWeight: activeTopic?.id === topic.id ? 500 : 400, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                        {topic.name}
                      </div>
                      <span style={{ fontSize: 10, fontWeight: 600, padding: '2px 6px', borderRadius: 4, background: `${weightageColor(topic.weightage)}20`, color: weightageColor(topic.weightage), flexShrink: 0 }}>
                        {weightageText(topic.weightage)}
                      </span>
                    </div>
                  ))}
                </div>
              ))
            )}
          </div>

          {/* Detail panel */}
          <div style={{ flex: 1, overflowY: 'auto', padding: '28px 36px', background: 'var(--bg)' }}>
            {!activeTopic ? (
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100%', color: 'var(--text-3)', fontSize: 13 }}>
                Select a topic from the left to view details
              </div>
            ) : (
              <>
                {/* Topic header */}
                <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 24 }}>
                  <div>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 24, fontWeight: 400, letterSpacing: '-0.4px', marginBottom: 8 }}>{activeTopic.name}</div>
                    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                      <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: `${weightageColor(activeTopic.weightage)}20`, color: weightageColor(activeTopic.weightage), border: `1px solid ${weightageColor(activeTopic.weightage)}40` }}>
                        {activeTopic.weightage?.toUpperCase()} WEIGHTAGE
                      </span>
                      {activeTopic.pyq_count > 0 && (
                        <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)', border: '1px solid #C5D2F8' }}>
                          Asked {activeTopic.pyq_count}× in PYQs
                        </span>
                      )}
                      <span style={{ fontSize: 11, padding: '3px 9px', borderRadius: 100, background: 'var(--bg)', color: 'var(--text-2)', border: '1px solid var(--border)' }}>
                        {activeTopic.unit}
                      </span>
                    </div>
                  </div>
                  <button onClick={() => handleStatusToggle(activeTopic)}
                    style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '8px 16px', border: `1.5px solid ${activeTopic.status === 'done' ? 'var(--green)' : 'var(--border)'}`, borderRadius: 8, background: activeTopic.status === 'done' ? 'var(--green-soft)' : 'white', color: activeTopic.status === 'done' ? 'var(--green)' : 'var(--text-2)', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: 'pointer' }}>
                    {activeTopic.status === 'done' ? '✓ Done' : 'Mark as done'}
                  </button>
                </div>

                {/* Videos */}
                {activeTopic.videos && activeTopic.videos.length > 0 && (
                  <div style={{ marginBottom: 28 }}>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400, marginBottom: 12 }}>Top Videos</div>
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 12 }}>
                      {activeTopic.videos.sort((a, b) => a.rank - b.rank).map(v => (
                        <a key={v.id} href={`https://youtube.com/watch?v=${v.youtube_id}`} target="_blank" rel="noreferrer" style={{ textDecoration: 'none' }}>
                          <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, overflow: 'hidden', cursor: 'pointer', transition: 'all 0.18s' }}>
                            <div style={{ height: 90, background: 'linear-gradient(135deg, #E8EDF8, #C5D2F8)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                              <div style={{ width: 32, height: 32, borderRadius: '50%', background: 'rgba(255,255,255,0.9)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                                <svg width="14" height="14" fill="currentColor" viewBox="0 0 24 24"><path d="M8 5v14l11-7z"/></svg>
                              </div>
                            </div>
                            <div style={{ padding: '10px 12px' }}>
                              <div style={{ fontSize: 12.5, fontWeight: 500, color: 'var(--text)', lineHeight: 1.4, marginBottom: 4, display: '-webkit-box', WebkitLineClamp: 2, WebkitBoxOrient: 'vertical', overflow: 'hidden' }}>{v.title}</div>
                              <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                                <span style={{ fontSize: 11, color: 'var(--text-3)' }}>{v.channel}</span>
                                <span style={{ fontSize: 10.5, color: 'var(--text-3)', background: 'var(--bg)', padding: '1px 6px', borderRadius: 4 }}>
                                  {Math.floor(v.duration_secs / 60)}:{String(v.duration_secs % 60).padStart(2, '0')}
                                </span>
                              </div>
                            </div>
                          </div>
                        </a>
                      ))}
                    </div>
                  </div>
                )}

                {/* PYQs for this topic */}
                <div>
                  <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400, marginBottom: 12 }}>
                    PYQ Questions {activePyqs.length > 0 && `(${activePyqs.length})`}
                  </div>
                  {activePyqs.length === 0 ? (
                    <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: '24px', textAlign: 'center', color: 'var(--text-3)', fontSize: 13 }}>
                      No PYQs for this topic yet. Upload a PYQ PDF to auto-extract questions.
                    </div>
                  ) : (
                    <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                      {activePyqs.map(q => {
                        const lastAttempt = q.attempts?.[0]
                        const scored = lastAttempt ? `${lastAttempt.score}/${q.marks}` : null
                        return (
                          <div key={q.id} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: '16px 18px' }}>
                            <div style={{ display: 'flex', gap: 8, marginBottom: 8, flexWrap: 'wrap' }}>
                              {q.year && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)' }}>{q.year}</span>}
                              {q.marks && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>{q.marks} marks</span>}
                              <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 7px', borderRadius: 5, background: 'var(--bg)', color: 'var(--text-2)', border: '1px solid var(--border)', textTransform: 'uppercase' }}>{q.type}</span>
                            </div>
                            <div style={{ fontSize: 13.5, color: 'var(--text)', lineHeight: 1.55, marginBottom: 12 }}>{q.question_text}</div>
                            <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                              <Link href={`/answer/${q.id}?type=pyq&marks=${q.marks}&question=${encodeURIComponent(q.question_text)}`}
                                style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                🎙️ Voice
                              </Link>
                              <Link href={`/answer/${q.id}?type=pyq&marks=${q.marks}&mode=upload&question=${encodeURIComponent(q.question_text)}`}
                                style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                📷 Upload
                              </Link>
                              {scored && (
                                <span style={{ marginLeft: 'auto', fontSize: 12, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: lastAttempt.score / q.marks >= 0.7 ? 'var(--green-soft)' : lastAttempt.score / q.marks >= 0.4 ? 'var(--amber-soft)' : 'var(--red-soft)', color: lastAttempt.score / q.marks >= 0.7 ? 'var(--green)' : lastAttempt.score / q.marks >= 0.4 ? 'var(--amber)' : 'var(--red)' }}>
                                  {scored}
                                </span>
                              )}
                            </div>
                          </div>
                        )
                      })}
                    </div>
                  )}
                </div>
              </>
            )}
          </div>
        </div>
      </div>
    </div>
  )
}
'@
Write-Host "Created: app\subjects\[id]\page.jsx" -ForegroundColor Green

# ── app/progress/page.jsx ──────────────────────────────────
Set-Content -Path "app\progress\page.jsx" -Value @'
'use client'
import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'
import { subjects as subjectsApi, pyqs as pyqsApi } from '@/lib/api'
import Sidebar from '@/components/layout/Sidebar'

export default function ProgressPage() {
  const { user, loading } = useAuth()
  const router = useRouter()
  const [subjects, setSubjects] = useState([])
  const [fetching, setFetching] = useState(true)

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  useEffect(() => {
    if (user) {
      subjectsApi.getAll()
        .then(setSubjects)
        .catch(console.error)
        .finally(() => setFetching(false))
    }
  }, [user])

  if (loading || !user) return null

  const totalTopics  = subjects.reduce((a, s) => a + (s.topics?.length || 0), 0)
  const doneTopics   = subjects.reduce((a, s) => a + (s.topics?.filter(t => t.status === 'done').length || 0), 0)
  const totalPyqs    = subjects.reduce((a, s) => a + (s.pyqs?.length || 0), 0)
  const overallPct   = totalTopics > 0 ? Math.round((doneTopics / totalTopics) * 100) : 0

  const getTopicColor = (topic) => {
    if (!topic.attempts || topic.attempts?.length === 0) return 'untouched'
    const scores = topic.attempts.map(a => a.score / a.max_score)
    const avg = scores.reduce((a, b) => a + b, 0) / scores.length
    if (avg >= 0.7) return 'strong'
    if (avg >= 0.4) return 'medium'
    return 'weak'
  }

  const colorMap = {
    strong:   { bg: 'var(--green-soft)',  color: 'var(--green)',  border: '#C6E8D4' },
    medium:   { bg: 'var(--amber-soft)',  color: 'var(--amber)',  border: '#F5DFB8' },
    weak:     { bg: 'var(--red-soft)',    color: 'var(--red)',    border: '#F5C9C4' },
    untouched:{ bg: 'var(--bg)',          color: 'var(--text-3)', border: 'var(--border)' }
  }

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <main style={{ marginLeft: 'var(--sidebar-w)', flex: 1, padding: '36px 40px', background: 'var(--bg)' }}>

        <div style={{ marginBottom: 28 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 28, fontWeight: 400, letterSpacing: '-0.4px' }}>Progress</div>
          <div style={{ fontSize: 13.5, color: 'var(--text-2)', marginTop: 4 }}>Your complete exam readiness picture.</div>
        </div>

        {/* Stats */}
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 12, marginBottom: 28 }}>
          {[
            ['Overall readiness', `${overallPct}%`, 'var(--accent)'],
            ['Topics done', `${doneTopics}/${totalTopics}`, 'var(--green)'],
            ['PYQs loaded', `${totalPyqs}`, 'var(--amber)'],
            ['Subjects', `${subjects.length}`, 'var(--text)']
          ].map(([label, value, color]) => (
            <div key={label} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '16px 18px' }}>
              <div style={{ fontSize: 10.5, fontWeight: 500, letterSpacing: '0.04em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 6 }}>{label}</div>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 28, fontWeight: 300, letterSpacing: '-0.8px', color }}>{value}</div>
            </div>
          ))}
        </div>

        {/* Per subject progress */}
        <div style={{ marginBottom: 28 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400, marginBottom: 14 }}>Subject breakdown</div>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
            {subjects.map(s => {
              const done  = s.topics?.filter(t => t.status === 'done').length || 0
              const total = s.topics?.length || 0
              const pct   = total > 0 ? Math.round((done / total) * 100) : 0
              const dl    = s.exam_date ? Math.ceil((new Date(s.exam_date) - new Date()) / 86400000) : null
              return (
                <div key={s.id} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '18px 20px' }}>
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400 }}>{s.name}</div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                      {dl !== null && <span style={{ fontSize: 11.5, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: dl <= 7 ? 'var(--red-soft)' : dl <= 14 ? 'var(--amber-soft)' : 'var(--green-soft)', color: dl <= 7 ? 'var(--red)' : dl <= 14 ? 'var(--amber)' : 'var(--green)' }}>{dl} days left</span>}
                      <span style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 300, color: pct >= 70 ? 'var(--green)' : pct >= 40 ? 'var(--amber)' : 'var(--red)' }}>{pct}%</span>
                    </div>
                  </div>
                  <div style={{ height: 4, background: 'var(--bg)', borderRadius: 100, overflow: 'hidden', marginBottom: 8 }}>
                    <div style={{ height: '100%', borderRadius: 100, background: `var(--${s.color || 'accent'})`, width: `${pct}%`, transition: 'width 1s ease' }} />
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 11.5, color: 'var(--text-3)' }}>
                    <span><strong style={{ color: 'var(--text-2)' }}>{done}/{total}</strong> topics done</span>
                    <span>{s.pyqs?.length || 0} PYQs loaded</span>
                  </div>
                </div>
              )
            })}
          </div>
        </div>

        {/* Topic heatmap */}
        {subjects.map(s => (
          s.topics && s.topics.length > 0 && (
            <div key={s.id} style={{ marginBottom: 28 }}>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400, marginBottom: 12 }}>
                {s.name} — Topic Heatmap
              </div>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 7 }}>
                {s.topics.map(t => {
                  const state = getTopicColor(t)
                  const c = colorMap[state]
                  return (
                    <div key={t.id} style={{ padding: '8px 12px', borderRadius: 8, background: c.bg, border: `1px solid ${c.border}`, cursor: 'pointer' }}>
                      <div style={{ fontSize: 12, fontWeight: 500, color: c.color, lineHeight: 1.3 }}>{t.name}</div>
                      <div style={{ fontSize: 10.5, color: c.color, opacity: 0.8, marginTop: 2 }}>
                        {t.status === 'done' ? '✓ done' : 'not done'} · {state}
                      </div>
                    </div>
                  )
                })}
              </div>
              <div style={{ display: 'flex', gap: 14, marginTop: 10 }}>
                {Object.entries(colorMap).map(([key, c]) => (
                  <div key={key} style={{ display: 'flex', alignItems: 'center', gap: 5, fontSize: 11, color: 'var(--text-3)' }}>
                    <div style={{ width: 8, height: 8, borderRadius: '50%', background: c.color }} />
                    {key.charAt(0).toUpperCase() + key.slice(1)}
                  </div>
                ))}
              </div>
            </div>
          )
        ))}

        {fetching && <div style={{ color: 'var(--text-3)', fontSize: 13 }}>Loading progress…</div>}

      </main>
    </div>
  )
}
'@
Write-Host "Created: app\progress\page.jsx" -ForegroundColor Green

# ── app/pyq-tracker/page.jsx ───────────────────────────────
Set-Content -Path "app\pyq-tracker\page.jsx" -Value @'
'use client'
import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'
import { subjects as subjectsApi, pyqs as pyqsApi } from '@/lib/api'
import Sidebar from '@/components/layout/Sidebar'
import Link from 'next/link'

export default function PYQTrackerPage() {
  const { user, loading } = useAuth()
  const router = useRouter()
  const [subjects, setSubjects] = useState([])
  const [allPyqs, setAllPyqs] = useState([])
  const [activeSubject, setActiveSubject] = useState('all')
  const [activeStatus, setActiveStatus] = useState('all')
  const [search, setSearch] = useState('')
  const [fetching, setFetching] = useState(true)
  const [expanded, setExpanded] = useState(null)

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  useEffect(() => {
    if (user) {
      subjectsApi.getAll().then(async (subs) => {
        setSubjects(subs)
        const pyqArrays = await Promise.all(subs.map(s => pyqsApi.getAll(s.id)))
        const flat = pyqArrays.flat().map((q, i) => ({
          ...q,
          subjectName: subs.find(s => s.id === q.subject_id)?.name || 'Unknown'
        }))
        setAllPyqs(flat)
      }).catch(console.error).finally(() => setFetching(false))
    }
  }, [user])

  if (loading || !user) return null

  const getStatus = (q) => {
    if (!q.attempts || q.attempts.length === 0) return 'unattempted'
    const best = Math.max(...q.attempts.map(a => a.score / a.max_score))
    if (best >= 0.7) return 'correct'
    if (best >= 0.4) return 'partial'
    return 'wrong'
  }

  const statusConfig = {
    correct:     { label: 'Correct',     bg: 'var(--green-soft)',  color: 'var(--green)',  border: '3px solid var(--green)' },
    partial:     { label: 'Partial',     bg: 'var(--amber-soft)',  color: 'var(--amber)',  border: '3px solid var(--amber)' },
    wrong:       { label: 'Wrong',       bg: 'var(--red-soft)',    color: 'var(--red)',    border: '3px solid var(--red)' },
    unattempted: { label: 'Not attempted', bg: 'var(--bg)', color: 'var(--text-3)', border: '3px solid var(--border-dark)' }
  }

  const filtered = allPyqs.filter(q => {
    if (activeSubject !== 'all' && q.subject_id !== activeSubject) return false
    if (activeStatus !== 'all' && getStatus(q) !== activeStatus) return false
    if (search && !q.question_text.toLowerCase().includes(search.toLowerCase())) return false
    return true
  })

  const years = [...new Set(allPyqs.map(q => q.year).filter(Boolean))].sort((a, b) => b - a)
  const grouped = years.reduce((acc, year) => {
    acc[year] = filtered.filter(q => q.year === year)
    return acc
  }, {})
  const noYear = filtered.filter(q => !q.year)
  if (noYear.length > 0) grouped['Unknown year'] = noYear

  const totalAttempted = allPyqs.filter(q => q.attempts && q.attempts.length > 0).length
  const totalCorrect   = allPyqs.filter(q => getStatus(q) === 'correct').length

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column' }}>

        {/* Topbar */}
        <div style={{ background: 'var(--surface)', borderBottom: '1px solid var(--border)', padding: '0 36px', height: 52, display: 'flex', alignItems: 'center', gap: 16, position: 'sticky', top: 0, zIndex: 10 }}>
          <span style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400 }}>PYQ Tracker</span>
          <div style={{ marginLeft: 'auto', position: 'relative' }}>
            <svg style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--text-3)' }} width="14" height="14" fill="none" viewBox="0 0 24 24" stroke="currentColor" strokeWidth="2"><circle cx="11" cy="11" r="8"/><path d="M21 21l-4.35-4.35"/></svg>
            <input value={search} onChange={e => setSearch(e.target.value)} placeholder="Search questions…"
              style={{ padding: '7px 12px 7px 32px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, color: 'var(--text)', background: 'var(--bg)', outline: 'none', width: 220 }} />
          </div>
        </div>

        <div style={{ display: 'flex', flex: 1, overflow: 'hidden' }}>

          {/* Filter sidebar */}
          <div style={{ width: 220, background: 'var(--surface)', borderRight: '1px solid var(--border)', padding: '16px 0', overflowY: 'auto', flexShrink: 0 }}>

            <div style={{ padding: '0 16px 12px' }}>
              <div style={{ fontSize: 10, fontWeight: 600, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 8, paddingTop: 8 }}>Subject</div>
              {[{ id: 'all', name: 'All subjects', count: allPyqs.length }, ...subjects.map(s => ({ id: s.id, name: s.name, count: allPyqs.filter(q => q.subject_id === s.id).length }))].map(s => (
                <div key={s.id} onClick={() => setActiveSubject(s.id)}
                  style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '6px 8px', borderRadius: 7, cursor: 'pointer', background: activeSubject === s.id ? 'var(--accent-soft)' : 'transparent', marginBottom: 2 }}>
                  <span style={{ fontSize: 13, color: activeSubject === s.id ? 'var(--accent)' : 'var(--text-2)', fontWeight: activeSubject === s.id ? 500 : 400 }}>{s.name}</span>
                  <span style={{ fontSize: 11, color: activeSubject === s.id ? 'var(--accent)' : 'var(--text-3)', background: activeSubject === s.id ? 'white' : 'var(--bg)', padding: '1px 7px', borderRadius: 100 }}>{s.count}</span>
                </div>
              ))}
            </div>

            <div style={{ padding: '0 16px 12px', borderTop: '1px solid var(--border)' }}>
              <div style={{ fontSize: 10, fontWeight: 600, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 8, paddingTop: 14 }}>Status</div>
              {['all', 'unattempted', 'correct', 'partial', 'wrong'].map(s => {
                const count = s === 'all' ? allPyqs.length : allPyqs.filter(q => getStatus(q) === s).length
                return (
                  <div key={s} onClick={() => setActiveStatus(s)}
                    style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '6px 8px', borderRadius: 7, cursor: 'pointer', background: activeStatus === s ? 'var(--accent-soft)' : 'transparent', marginBottom: 2 }}>
                    <span style={{ fontSize: 13, color: activeStatus === s ? 'var(--accent)' : 'var(--text-2)', fontWeight: activeStatus === s ? 500 : 400, textTransform: 'capitalize' }}>{s === 'all' ? 'All' : s}</span>
                    <span style={{ fontSize: 11, color: 'var(--text-3)', background: 'var(--bg)', padding: '1px 7px', borderRadius: 100 }}>{count}</span>
                  </div>
                )
              })}
            </div>

          </div>

          {/* Main content */}
          <div style={{ flex: 1, overflowY: 'auto', padding: '24px 32px', background: 'var(--bg)' }}>

            {/* Stats */}
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 10, marginBottom: 24 }}>
              {[
                ['Total PYQs', allPyqs.length, 'var(--text)'],
                ['Attempted', totalAttempted, 'var(--accent)'],
                ['Correct', totalCorrect, 'var(--green)'],
                ['Remaining', allPyqs.length - totalAttempted, 'var(--amber)']
              ].map(([l, v, c]) => (
                <div key={l} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 11, padding: '14px 16px' }}>
                  <div style={{ fontSize: 10.5, fontWeight: 500, textTransform: 'uppercase', letterSpacing: '0.04em', color: 'var(--text-3)', marginBottom: 5 }}>{l}</div>
                  <div style={{ fontFamily: 'var(--font-serif)', fontSize: 26, fontWeight: 300, letterSpacing: '-0.8px', color: c }}>{v}</div>
                </div>
              ))}
            </div>

            {fetching ? (
              <div style={{ color: 'var(--text-3)', fontSize: 13 }}>Loading PYQs…</div>
            ) : filtered.length === 0 ? (
              <div style={{ textAlign: 'center', padding: '60px 40px', color: 'var(--text-3)', fontSize: 13 }}>
                <div style={{ fontSize: 32, marginBottom: 12 }}>📋</div>
                No PYQs found. Upload PYQ PDFs from the Topics page to get started.
              </div>
            ) : (
              Object.entries(grouped).map(([year, qs]) => (
                qs.length > 0 && (
                  <div key={year} style={{ marginBottom: 28 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 12 }}>
                      <div style={{ fontFamily: 'var(--font-serif)', fontSize: 22, fontWeight: 300, color: 'var(--text)' }}>{year}</div>
                      <div style={{ flex: 1, height: 1, background: 'var(--border)' }} />
                      <span style={{ fontSize: 11, color: 'var(--text-3)' }}>{qs.length} questions</span>
                    </div>
                    {qs.map(q => {
                      const status = getStatus(q)
                      const sc = statusConfig[status]
                      const lastAttempt = q.attempts?.[0]
                      const isExpanded = expanded === q.id
                      return (
                        <div key={q.id} onClick={() => setExpanded(isExpanded ? null : q.id)}
                          style={{ background: 'var(--surface)', borderRadius: 12, marginBottom: 10, overflow: 'hidden', cursor: 'pointer', borderLeft: sc.border, border: '1px solid var(--border)', borderLeftWidth: 3, borderLeftColor: sc.color }}>
                          <div style={{ display: 'flex', alignItems: 'flex-start', gap: 14, padding: '16px 18px' }}>
                            <div style={{ flex: 1, minWidth: 0 }}>
                              <div style={{ display: 'flex', gap: 6, marginBottom: 7, flexWrap: 'wrap' }}>
                                <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)' }}>{q.subjectName}</span>
                                {q.marks && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>{q.marks} marks</span>}
                              </div>
                              <div style={{ fontSize: 14, color: 'var(--text)', lineHeight: 1.55 }}>{q.question_text}</div>
                            </div>
                            <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: 6, flexShrink: 0 }}>
                              {lastAttempt ? (
                                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, fontWeight: 300, color: sc.color }}>{lastAttempt.score}<span style={{ fontSize: 11, color: 'var(--text-3)', fontFamily: 'var(--font-sans)' }}>/{lastAttempt.max_score}</span></div>
                              ) : (
                                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, fontWeight: 300, color: 'var(--text-3)' }}>—</div>
                              )}
                              <span style={{ fontSize: 10.5, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: sc.bg, color: sc.color }}>{sc.label}</span>
                            </div>
                          </div>

                          {isExpanded && (
                            <div onClick={e => e.stopPropagation()} style={{ borderTop: '1px solid var(--border)', padding: '14px 18px', background: 'var(--bg)' }}>
                              {lastAttempt?.feedback && (
                                <div style={{ background: 'white', border: '1px solid var(--border)', borderRadius: 8, padding: '12px 14px', marginBottom: 12, fontSize: 13, color: 'var(--text-2)', lineHeight: 1.6 }}>
                                  <div style={{ fontSize: 10.5, fontWeight: 600, letterSpacing: '0.06em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 5 }}>Last feedback</div>
                                  {lastAttempt.feedback}
                                </div>
                              )}
                              <div style={{ display: 'flex', gap: 8 }}>
                                <Link href={`/answer/${q.id}?type=pyq&marks=${q.marks || 10}&question=${encodeURIComponent(q.question_text)}`}
                                  style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '7px 13px', borderRadius: 7, border: '1px solid var(--border)', background: 'white', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                  🎙️ {lastAttempt ? 'Re-attempt' : 'Answer'} by Voice
                                </Link>
                                <Link href={`/answer/${q.id}?type=pyq&marks=${q.marks || 10}&mode=upload&question=${encodeURIComponent(q.question_text)}`}
                                  style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '7px 13px', borderRadius: 7, border: '1px solid var(--border)', background: 'white', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                  📷 {lastAttempt ? 'Re-upload' : 'Upload'} Handwritten
                                </Link>
                              </div>
                            </div>
                          )}
                        </div>
                      )
                    })}
                  </div>
                )
              ))
            )}
          </div>
        </div>
      </div>
    </div>
  )
}
'@
Write-Host "Created: app\pyq-tracker\page.jsx" -ForegroundColor Green

# ── app/answer/[id]/page.jsx ───────────────────────────────
Set-Content -Path "app\answer\[id]\page.jsx" -Value @'
'use client'
import { useEffect, useRef, useState } from 'react'
import { useParams, useSearchParams, useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'
import { attempts as attemptsApi } from '@/lib/api'
import Sidebar from '@/components/layout/Sidebar'
import Link from 'next/link'

export default function AnswerPage() {
  const { id } = useParams()
  const searchParams = useSearchParams()
  const { user, loading } = useAuth()
  const router = useRouter()

  const question = decodeURIComponent(searchParams.get('question') || '')
  const marks    = parseInt(searchParams.get('marks') || '10')
  const type     = searchParams.get('type') || 'pyq'
  const initMode = searchParams.get('mode') || 'voice'

  const [mode, setMode]               = useState(initMode)
  const [recording, setRecording]     = useState(false)
  const [audioBlob, setAudioBlob]     = useState(null)
  const [transcript, setTranscript]   = useState('')
  const [imageFile, setImageFile]     = useState(null)
  const [imagePreview, setImagePreview] = useState(null)
  const [submitting, setSubmitting]   = useState(false)
  const [result, setResult]           = useState(null)
  const [timer, setTimer]             = useState(0)

  const mediaRef  = useRef(null)
  const chunksRef = useRef([])
  const timerRef  = useRef(null)

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  const startRecording = async () => {
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true })
      const mr = new MediaRecorder(stream)
      mediaRef.current = mr
      chunksRef.current = []
      mr.ondataavailable = e => chunksRef.current.push(e.data)
      mr.onstop = () => {
        const blob = new Blob(chunksRef.current, { type: 'audio/webm' })
        setAudioBlob(blob)
        setTranscript('Recording complete. Click "Evaluate my answer" to get your score.')
      }
      mr.start()
      setRecording(true)
      setTimer(0)
      timerRef.current = setInterval(() => setTimer(t => t + 1), 1000)
    } catch (err) {
      alert('Microphone access denied. Please allow microphone access.')
    }
  }

  const stopRecording = () => {
    mediaRef.current?.stop()
    mediaRef.current?.stream.getTracks().forEach(t => t.stop())
    clearInterval(timerRef.current)
    setRecording(false)
  }

  const handleImageUpload = (e) => {
    const file = e.target.files[0]
    if (!file) return
    setImageFile(file)
    const reader = new FileReader()
    reader.onload = e => setImagePreview(e.target.result)
    reader.readAsDataURL(file)
  }

  const handleSubmit = async () => {
    setSubmitting(true)
    try {
      const data = { question_text: question, max_score: marks }
      if (type === 'pyq') data.pyq_id = id
      else { data.model_paper_id = id; data.question_index = 0 }

      let attempt
      if (mode === 'voice') {
        if (!audioBlob) return alert('Please record your answer first')
        attempt = await attemptsApi.submitVoice(audioBlob, data)
      } else {
        if (!imageFile) return alert('Please upload an image first')
        attempt = await attemptsApi.submitUpload(imageFile, data)
      }

      setResult(attempt)
    } catch (err) {
      alert('Evaluation failed: ' + err.message)
    } finally {
      setSubmitting(false)
    }
  }

  const formatTimer = (s) => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`

  const scoreColor = result
    ? result.score / result.max_score >= 0.7 ? 'var(--green)'
    : result.score / result.max_score >= 0.4 ? 'var(--amber)'
    : 'var(--red)'
    : 'var(--text)'

  if (loading || !user) return null

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column' }}>

        {/* Topbar */}
        <div style={{ background: 'var(--surface)', borderBottom: '1px solid var(--border)', padding: '0 32px', height: 52, display: 'flex', alignItems: 'center', gap: 16, position: 'sticky', top: 0, zIndex: 10 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, color: 'var(--text-3)' }}>
            <Link href={type === 'pyq' ? '/pyq-tracker' : '/papers'} style={{ color: 'var(--text-3)', textDecoration: 'none' }}>{type === 'pyq' ? 'PYQ Tracker' : 'Model Papers'}</Link>
            <span>›</span>
            <span style={{ color: 'var(--text)', fontWeight: 500 }}>Answer Question</span>
          </div>
        </div>

        {/* Two-column layout */}
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 400px', flex: 1, minHeight: 'calc(100vh - 52px)' }}>

          {/* Left — Question + Answer */}
          <div style={{ padding: '32px 36px', borderRight: '1px solid var(--border)', overflowY: 'auto', background: 'var(--bg)' }}>

            {/* Question card */}
            <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 14, padding: '24px 28px', marginBottom: 24 }}>
              <div style={{ display: 'flex', gap: 8, marginBottom: 14, flexWrap: 'wrap' }}>
                <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)' }}>{type === 'pyq' ? 'PYQ' : 'Model Paper'}</span>
                <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>{marks} marks</span>
              </div>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 19, fontWeight: 400, lineHeight: 1.55, letterSpacing: '-0.2px', color: 'var(--text)', marginBottom: 14 }}>
                {question || 'No question text provided.'}
              </div>
            </div>

            {/* Mode toggle */}
            <div style={{ display: 'flex', gap: 10, marginBottom: 20 }}>
              {[['voice', '🎙️', 'Answer by Voice', 'Speak your answer aloud'], ['upload', '📷', 'Upload Handwritten', 'Photo of your written answer']].map(([m, icon, title, desc]) => (
                <div key={m} onClick={() => { setMode(m); setResult(null) }}
                  style={{ flex: 1, display: 'flex', alignItems: 'center', gap: 10, padding: '13px 16px', border: `1.5px solid ${mode === m ? (m === 'voice' ? 'var(--green)' : 'var(--accent)') : 'var(--border)'}`, borderRadius: 12, background: mode === m ? (m === 'voice' ? 'var(--green-soft)' : 'var(--accent-soft)') : 'var(--surface)', cursor: 'pointer' }}>
                  <div style={{ width: 36, height: 36, borderRadius: 10, background: 'white', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 18, flexShrink: 0 }}>{icon}</div>
                  <div>
                    <div style={{ fontSize: 13.5, fontWeight: 500, color: mode === m ? (m === 'voice' ? 'var(--green)' : 'var(--accent)') : 'var(--text)' }}>{title}</div>
                    <div style={{ fontSize: 11.5, color: mode === m ? (m === 'voice' ? '#5fa87a' : '#6080d8') : 'var(--text-3)' }}>{desc}</div>
                  </div>
                </div>
              ))}
            </div>

            {/* Voice mode */}
            {mode === 'voice' && (
              <>
                <div style={{ background: recording ? '#FFF8F7' : 'var(--surface)', border: `1.5px solid ${recording ? 'var(--red)' : 'var(--border)'}`, borderRadius: 14, padding: '36px 28px', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 16, marginBottom: 16, textAlign: 'center' }}>
                  <button onClick={recording ? stopRecording : startRecording}
                    style={{ width: 72, height: 72, borderRadius: '50%', border: 'none', background: recording ? 'var(--red)' : 'var(--text)', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 28, boxShadow: `0 4px 20px ${recording ? 'rgba(217,79,61,0.4)' : 'rgba(28,27,24,0.25)'}`, animation: recording ? 'pulse 1.5s ease-in-out infinite' : 'none' }}>
                    {recording ? '⏹️' : '🎙️'}
                  </button>
                  {recording && <div style={{ fontFamily: 'var(--font-serif)', fontSize: 22, fontWeight: 300, color: 'var(--red)', letterSpacing: 2 }}>{formatTimer(timer)}</div>}
                  <div style={{ fontSize: 14, fontWeight: 500, color: recording ? 'var(--red)' : 'var(--text-2)' }}>
                    {recording ? 'Recording… tap to stop' : audioBlob ? 'Recording complete — ready to evaluate' : 'Tap to start speaking your answer'}
                  </div>
                </div>
                {transcript && (
                  <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '14px 16px', marginBottom: 16 }}>
                    <div style={{ fontSize: 10.5, fontWeight: 600, letterSpacing: '0.06em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 6 }}>Status</div>
                    <div style={{ fontSize: 13, color: 'var(--text)' }}>{transcript}</div>
                  </div>
                )}
              </>
            )}

            {/* Upload mode */}
            {mode === 'upload' && (
              <>
                {!imagePreview ? (
                  <label style={{ display: 'block', background: 'var(--surface)', border: '2px dashed var(--border-dark)', borderRadius: 14, padding: '44px 28px', textAlign: 'center', cursor: 'pointer', marginBottom: 16 }}>
                    <div style={{ fontSize: 36, marginBottom: 10 }}>📄</div>
                    <div style={{ fontSize: 15, fontWeight: 500, color: 'var(--text)', marginBottom: 4 }}>Drop your photo here</div>
                    <div style={{ fontSize: 12.5, color: 'var(--text-3)' }}>Drag & drop or click to browse · JPG, PNG accepted</div>
                    <input type="file" accept="image/*" style={{ display: 'none' }} onChange={handleImageUpload} />
                  </label>
                ) : (
                  <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, overflow: 'hidden', marginBottom: 16 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '10px 14px', background: 'var(--bg)', borderBottom: '1px solid var(--border)' }}>
                      <span style={{ fontSize: 13, fontWeight: 500, flex: 1 }}>{imageFile?.name}</span>
                      <button onClick={() => { setImageFile(null); setImagePreview(null) }} style={{ background: 'none', border: 'none', color: 'var(--red)', fontSize: 12, cursor: 'pointer' }}>Remove</button>
                    </div>
                    <img src={imagePreview} alt="Answer" style={{ width: '100%', maxHeight: 280, objectFit: 'contain', background: 'var(--bg)', display: 'block' }} />
                  </div>
                )}
              </>
            )}

            <div style={{ background: 'var(--amber-soft)', border: '1px solid #F5DFB8', borderRadius: 10, padding: '12px 16px', marginBottom: 16, display: 'flex', gap: 10 }}>
              <span style={{ fontSize: 15 }}>💡</span>
              <span style={{ fontSize: 12.5, color: 'var(--amber)' }}>Structure your answer: define the concept → explain working → give example → add analysis for full marks.</span>
            </div>

            <button onClick={handleSubmit} disabled={submitting || (!audioBlob && mode === 'voice') || (!imageFile && mode === 'upload')}
              style={{ width: '100%', padding: 14, background: submitting ? 'var(--accent)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 10, fontFamily: 'var(--font-sans)', fontSize: 14, fontWeight: 500, cursor: submitting ? 'not-allowed' : 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8, opacity: (!audioBlob && mode === 'voice') || (!imageFile && mode === 'upload') ? 0.4 : 1 }}>
              {submitting ? '⏳ Evaluating…' : '✍️ Evaluate my answer'}
            </button>

          </div>

          {/* Right — Result */}
          <div style={{ background: 'var(--surface)', overflowY: 'auto', display: 'flex', flexDirection: 'column' }}>
            {!result && !submitting && (
              <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 14, padding: 40, textAlign: 'center' }}>
                <div style={{ width: 64, height: 64, borderRadius: 18, background: 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 28 }}>🧠</div>
                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, fontWeight: 400 }}>Evaluation will appear here</div>
                <div style={{ fontSize: 13, color: 'var(--text-3)', maxWidth: 260 }}>Answer the question using voice or handwritten upload, then submit.</div>
              </div>
            )}

            {submitting && (
              <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 16, padding: 40, textAlign: 'center' }}>
                <div style={{ width: 56, height: 56, borderRadius: '50%', background: 'var(--accent-soft)', display: 'flex', alignItems: 'center', justifyContent: 'center', animation: 'pulse 1.5s ease-in-out infinite' }}>
                  <svg width="26" height="26" fill="none" viewBox="0 0 24 24" stroke="var(--accent)" strokeWidth="1.8"><circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 3"/></svg>
                </div>
                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, fontWeight: 400, color: 'var(--text)' }}>Evaluating your answer…</div>
                <div style={{ fontSize: 13, color: 'var(--text-3)' }}>AI is reading and scoring your response</div>
              </div>
            )}

            {result && (
              <div style={{ padding: 28 }}>
                {/* Score */}
                <div style={{ display: 'flex', alignItems: 'center', gap: 18, padding: '20px 22px', borderRadius: 14, marginBottom: 24, background: result.score / result.max_score >= 0.7 ? 'var(--green-soft)' : result.score / result.max_score >= 0.4 ? 'var(--amber-soft)' : 'var(--red-soft)', border: `1px solid ${result.score / result.max_score >= 0.7 ? '#C6E8D4' : result.score / result.max_score >= 0.4 ? '#F5DFB8' : '#F5C9C4'}` }}>
                  <div style={{ width: 70, height: 70, borderRadius: '50%', background: 'white', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 26, fontWeight: 400, color: scoreColor, lineHeight: 1 }}>{result.score}</div>
                    <div style={{ fontSize: 11, color: 'var(--text-3)', marginTop: 1 }}>out of {result.max_score}</div>
                  </div>
                  <div style={{ flex: 1 }}>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, fontWeight: 400, color: scoreColor, marginBottom: 3 }}>
                      {result.score / result.max_score >= 0.7 ? 'Great answer' : result.score / result.max_score >= 0.4 ? 'Good attempt' : 'Needs improvement'}
                    </div>
                    <div style={{ fontSize: 12, color: 'var(--text-2)' }}>{result.feedback}</div>
                    <div style={{ height: 4, background: 'rgba(0,0,0,0.08)', borderRadius: 100, overflow: 'hidden', marginTop: 8 }}>
                      <div style={{ height: '100%', borderRadius: 100, background: scoreColor, width: `${Math.round(result.score / result.max_score * 100)}%` }} />
                    </div>
                  </div>
                </div>

                {/* Correct */}
                {result.correct_points?.length > 0 && (
                  <div style={{ marginBottom: 16 }}>
                    <div style={{ fontSize: 11, fontWeight: 600, letterSpacing: '0.07em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 8 }}>What you got right</div>
                    {result.correct_points.map((p, i) => (
                      <div key={i} style={{ display: 'flex', gap: 9, padding: '9px 12px', background: 'var(--green-soft)', border: '1px solid #C6E8D4', borderRadius: 8, marginBottom: 6, fontSize: 13, color: '#1e5c3a', lineHeight: 1.5 }}>
                        <div style={{ width: 6, height: 6, borderRadius: '50%', background: 'var(--green)', flexShrink: 0, marginTop: 5 }} />{p}
                      </div>
                    ))}
                  </div>
                )}

                {/* Missing */}
                {result.missing_points?.length > 0 && (
                  <div style={{ marginBottom: 16 }}>
                    <div style={{ fontSize: 11, fontWeight: 600, letterSpacing: '0.07em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 8 }}>What was missing</div>
                    {result.missing_points.map((p, i) => (
                      <div key={i} style={{ display: 'flex', gap: 9, padding: '9px 12px', background: 'var(--red-soft)', border: '1px solid #F5C9C4', borderRadius: 8, marginBottom: 6, fontSize: 13, color: '#a0382a', lineHeight: 1.5 }}>
                        <div style={{ width: 6, height: 6, borderRadius: '50%', background: 'var(--red)', flexShrink: 0, marginTop: 5 }} />{p}
                      </div>
                    ))}
                  </div>
                )}

                {/* Model answer */}
                {result.model_answer && (
                  <div style={{ marginBottom: 20 }}>
                    <div style={{ fontSize: 11, fontWeight: 600, letterSpacing: '0.07em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 8 }}>Model answer</div>
                    <div style={{ background: 'var(--bg)', border: '1px solid var(--border)', borderRadius: 10, padding: '14px 16px', fontSize: 13, color: 'var(--text)', lineHeight: 1.7 }}>{result.model_answer}</div>
                  </div>
                )}

                {/* Actions */}
                <div style={{ display: 'flex', flexDirection: 'column', gap: 8, paddingTop: 16, borderTop: '1px solid var(--border)' }}>
                  <button onClick={() => { setResult(null); setAudioBlob(null); setTranscript(''); setImageFile(null); setImagePreview(null) }}
                    style={{ padding: '11px', background: 'var(--text)', color: 'white', border: 'none', borderRadius: 9, fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: 'pointer' }}>
                    🔄 Try again
                  </button>
                  <button onClick={() => router.back()}
                    style={{ padding: '11px', background: 'var(--bg)', color: 'var(--text-2)', border: '1px solid var(--border)', borderRadius: 9, fontFamily: 'var(--font-sans)', fontSize: 13, cursor: 'pointer' }}>
                    ← Back
                  </button>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>

      <style>{`@keyframes pulse { 0%,100%{transform:scale(1)} 50%{transform:scale(1.06)} }`}</style>
    </div>
  )
}
'@
Write-Host "Created: app\answer\[id]\page.jsx" -ForegroundColor Green

# ── app/papers/page.jsx ────────────────────────────────────
Set-Content -Path "app\papers\page.jsx" -Value @'
'use client'
import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'
import { subjects as subjectsApi, papers as papersApi } from '@/lib/api'
import Sidebar from '@/components/layout/Sidebar'
import Link from 'next/link'

export default function PapersPage() {
  const { user, loading } = useAuth()
  const router = useRouter()
  const [subjects, setSubjects] = useState([])
  const [papers, setPapers] = useState([])
  const [fetching, setFetching] = useState(true)
  const [view, setView] = useState('list')
  const [activePaper, setActivePaper] = useState(null)
  const [generating, setGenerating] = useState(false)
  const [form, setForm] = useState({ subject_id: '', total_marks: 100, difficulty: 'medium', distribution: { two_mark: 10, five_mark: 4, ten_mark: 6 } })

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  useEffect(() => {
    if (user) {
      subjectsApi.getAll().then(async subs => {
        setSubjects(subs)
        if (subs.length > 0) {
          setForm(f => ({ ...f, subject_id: subs[0].id }))
          const allPapers = await Promise.all(subs.map(s => papersApi.getAll(s.id)))
          setPapers(allPapers.flat().sort((a, b) => new Date(b.generated_at) - new Date(a.generated_at)))
        }
      }).catch(console.error).finally(() => setFetching(false))
    }
  }, [user])

  if (loading || !user) return null

  const handleGenerate = async (e) => {
    e.preventDefault()
    if (!form.subject_id) return alert('Please select a subject')
    setGenerating(true)
    try {
      const paper = await papersApi.generate(form)
      setPapers(p => [paper, ...p])
      setActivePaper(paper)
      setView('paper')
    } catch (err) {
      alert('Error: ' + err.message)
    } finally {
      setGenerating(false)
    }
  }

  const scoreColor = (p) => {
    if (!p.total_score) return 'var(--text-3)'
    const pct = p.total_score / p.max_score
    return pct >= 0.7 ? 'var(--green)' : pct >= 0.4 ? 'var(--amber)' : 'var(--red)'
  }

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column' }}>

        {/* Topbar */}
        <div style={{ background: 'var(--surface)', borderBottom: '1px solid var(--border)', padding: '0 36px', height: 52, display: 'flex', alignItems: 'center', position: 'sticky', top: 0, zIndex: 10 }}>
          <span style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400 }}>
            {view === 'list' ? 'Model Papers' : view === 'generate' ? 'Generate Paper' : activePaper?.title}
          </span>
          <div style={{ marginLeft: 'auto', display: 'flex', gap: 10 }}>
            {view !== 'list' && (
              <button onClick={() => setView('list')}
                style={{ padding: '6px 12px', border: '1px solid var(--border)', borderRadius: 7, background: 'white', fontFamily: 'var(--font-sans)', fontSize: 12.5, cursor: 'pointer', color: 'var(--text-2)' }}>
                ← Back
              </button>
            )}
            {view === 'list' && (
              <button onClick={() => setView('generate')}
                style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '7px 16px', background: 'var(--text)', color: 'white', border: 'none', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: 'pointer' }}>
                ⚡ Generate New Paper
              </button>
            )}
          </div>
        </div>

        {/* List view */}
        {view === 'list' && (
          <div style={{ padding: '36px 40px', background: 'var(--bg)', flex: 1 }}>

            {/* Stats */}
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 12, marginBottom: 28 }}>
              {[
                ['Papers generated', papers.length, 'var(--text)'],
                ['Attempted', papers.filter(p => p.status !== 'not_started').length, 'var(--accent)'],
                ['Completed', papers.filter(p => p.status === 'complete').length, 'var(--green)'],
                ['Not started', papers.filter(p => p.status === 'not_started').length, 'var(--amber)']
              ].map(([l, v, c]) => (
                <div key={l} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '16px 18px' }}>
                  <div style={{ fontSize: 10.5, fontWeight: 500, textTransform: 'uppercase', letterSpacing: '0.04em', color: 'var(--text-3)', marginBottom: 6 }}>{l}</div>
                  <div style={{ fontFamily: 'var(--font-serif)', fontSize: 28, fontWeight: 300, letterSpacing: '-0.8px', color: c }}>{v}</div>
                </div>
              ))}
            </div>

            {/* Generate CTA */}
            <div onClick={() => setView('generate')} style={{ background: 'var(--text)', borderRadius: 16, padding: '24px 28px', display: 'flex', alignItems: 'center', gap: 20, marginBottom: 28, cursor: 'pointer' }}>
              <div style={{ width: 52, height: 52, borderRadius: 14, background: 'rgba(255,255,255,0.1)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 24 }}>📝</div>
              <div style={{ flex: 1 }}>
                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, color: 'white', marginBottom: 3 }}>Generate a fresh model paper</div>
                <div style={{ fontSize: 13, color: 'rgba(255,255,255,0.5)' }}>AI builds a realistic exam paper from your syllabus and PYQ patterns.</div>
              </div>
              <svg width="20" height="20" fill="none" viewBox="0 0 24 24" stroke="rgba(255,255,255,0.4)" strokeWidth="1.8"><path d="M9 18l6-6-6-6"/></svg>
            </div>

            {/* Papers list */}
            {fetching ? <div style={{ color: 'var(--text-3)', fontSize: 13 }}>Loading papers…</div> : (
              papers.length === 0 ? (
                <div style={{ textAlign: 'center', padding: '60px 40px', color: 'var(--text-3)' }}>
                  <div style={{ fontSize: 36, marginBottom: 12 }}>📄</div>
                  <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, color: 'var(--text)', marginBottom: 8 }}>No papers yet</div>
                  <div style={{ fontSize: 13, marginBottom: 20 }}>Generate your first model paper to start practising.</div>
                </div>
              ) : (
                <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                  {papers.map(p => (
                    <div key={p.id} onClick={() => { setActivePaper(p); setView('paper') }}
                      style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '18px 20px', cursor: 'pointer', display: 'flex', alignItems: 'center', gap: 16, transition: 'all 0.15s' }}>
                      <div style={{ width: 42, height: 42, borderRadius: 10, background: p.status === 'complete' ? 'var(--green-soft)' : 'var(--accent-soft)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 18, flexShrink: 0 }}>
                        {p.status === 'complete' ? '✅' : '📄'}
                      </div>
                      <div style={{ flex: 1, minWidth: 0 }}>
                        <div style={{ fontSize: 14, fontWeight: 500, color: 'var(--text)', marginBottom: 3, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{p.title}</div>
                        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                          <span style={{ fontSize: 11, color: 'var(--text-3)' }}>{p.max_score} marks</span>
                          <span style={{ fontSize: 11, color: 'var(--text-3)' }}>·</span>
                          <span style={{ fontSize: 11, color: 'var(--text-3)', textTransform: 'capitalize' }}>{p.difficulty}</span>
                          <span style={{ fontSize: 11, color: 'var(--text-3)' }}>·</span>
                          <span style={{ fontSize: 11, color: 'var(--text-3)' }}>{new Date(p.generated_at).toLocaleDateString()}</span>
                        </div>
                      </div>
                      <div style={{ textAlign: 'right', flexShrink: 0 }}>
                        {p.total_score != null
                          ? <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 300, color: scoreColor(p) }}>{p.total_score}<span style={{ fontSize: 11, color: 'var(--text-3)', fontFamily: 'var(--font-sans)' }}>/{p.max_score}</span></div>
                          : <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 300, color: 'var(--text-3)' }}>—</div>
                        }
                        <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: p.status === 'complete' ? 'var(--green-soft)' : p.status === 'in_progress' ? 'var(--amber-soft)' : 'var(--accent-soft)', color: p.status === 'complete' ? 'var(--green)' : p.status === 'in_progress' ? 'var(--amber)' : 'var(--accent)' }}>
                          {p.status === 'complete' ? 'Complete' : p.status === 'in_progress' ? 'In progress' : 'Not started'}
                        </span>
                      </div>
                    </div>
                  ))}
                </div>
              )
            )}
          </div>
        )}

        {/* Generate view */}
        {view === 'generate' && (
          <div style={{ flex: 1, display: 'flex', alignItems: 'flex-start', justifyContent: 'center', padding: '48px 40px', background: 'var(--bg)' }}>
            <div style={{ width: '100%', maxWidth: 600 }}>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 24, fontWeight: 400, letterSpacing: '-0.4px', marginBottom: 6 }}>Generate a model paper</div>
              <div style={{ fontSize: 13.5, color: 'var(--text-2)', marginBottom: 28 }}>Configure below and AI will build a realistic paper in seconds.</div>

              <form onSubmit={handleGenerate}>
                {/* Subject */}
                <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 14, padding: 24, marginBottom: 14 }}>
                  <div style={{ fontSize: 10.5, fontWeight: 600, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 14, paddingBottom: 10, borderBottom: '1px solid var(--border)' }}>Basic configuration</div>

                  <div style={{ marginBottom: 16 }}>
                    <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>Subject</label>
                    <select value={form.subject_id} onChange={e => setForm({ ...form, subject_id: e.target.value })}
                      style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none', background: 'white' }}>
                      {subjects.map(s => <option key={s.id} value={s.id}>{s.name}</option>)}
                    </select>
                  </div>

                  <div style={{ marginBottom: 16 }}>
                    <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>Total marks</label>
                    <select value={form.total_marks} onChange={e => setForm({ ...form, total_marks: parseInt(e.target.value) })}
                      style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none', background: 'white' }}>
                      <option value={100}>100 marks (full exam)</option>
                      <option value={60}>60 marks (mid-sem)</option>
                      <option value={40}>40 marks (unit test)</option>
                    </select>
                  </div>

                  <div>
                    <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 8 }}>Difficulty</label>
                    <div style={{ display: 'flex', gap: 8 }}>
                      {[['easy', 'var(--green)', 'var(--green-soft)'], ['medium', 'var(--amber)', 'var(--amber-soft)'], ['hard', 'var(--red)', 'var(--red-soft)'], ['mixed', 'var(--accent)', 'var(--accent-soft)']].map(([d, c, bg]) => (
                        <button key={d} type="button" onClick={() => setForm({ ...form, difficulty: d })}
                          style={{ flex: 1, padding: '8px', borderRadius: 8, border: `1.5px solid ${form.difficulty === d ? c : 'var(--border)'}`, background: form.difficulty === d ? bg : 'var(--surface)', color: form.difficulty === d ? c : 'var(--text-2)', fontFamily: 'var(--font-sans)', fontSize: 12.5, fontWeight: form.difficulty === d ? 500 : 400, cursor: 'pointer', textTransform: 'capitalize' }}>
                          {d}
                        </button>
                      ))}
                    </div>
                  </div>
                </div>

                <button type="submit" disabled={generating}
                  style={{ width: '100%', padding: 15, background: generating ? 'var(--accent)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 11, fontFamily: 'var(--font-sans)', fontSize: 14.5, fontWeight: 500, cursor: generating ? 'not-allowed' : 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 9 }}>
                  {generating ? '⏳ Generating paper…' : '⚡ Generate paper now'}
                </button>
              </form>
            </div>
          </div>
        )}

        {/* Paper view */}
        {view === 'paper' && activePaper && (
          <div style={{ padding: '32px 40px', background: 'var(--bg)', flex: 1, overflowY: 'auto' }}>
            <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 14, padding: '20px 24px', marginBottom: 24 }}>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 400, marginBottom: 6 }}>{activePaper.title}</div>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                {['AI-generated · PYQ style', `${activePaper.max_score} marks`, activePaper.difficulty].map((c, i) => (
                  <span key={i} style={{ fontSize: 11, padding: '3px 9px', borderRadius: 100, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)' }}>{c}</span>
                ))}
              </div>
            </div>

            <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              {(Array.isArray(activePaper.questions) ? activePaper.questions : []).map((q, i) => (
                <div key={i} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '18px 20px' }}>
                  <div style={{ display: 'flex', gap: 8, marginBottom: 10, flexWrap: 'wrap' }}>
                    <span style={{ fontSize: 11, fontWeight: 600, color: 'var(--text-3)' }}>Q{i + 1}</span>
                    {q.marks && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>{q.marks} marks</span>}
                    {q.topic_name && <span style={{ fontSize: 10.5, padding: '2px 8px', borderRadius: 100, background: 'var(--bg)', color: 'var(--text-2)', border: '1px solid var(--border)' }}>{q.topic_name}</span>}
                    {q.section && <span style={{ fontSize: 10.5, padding: '2px 8px', borderRadius: 100, background: 'var(--bg)', color: 'var(--text-2)', border: '1px solid var(--border)' }}>Section {q.section}</span>}
                  </div>
                  <div style={{ fontSize: 14, color: 'var(--text)', lineHeight: 1.6, marginBottom: 12 }}>{q.question_text}</div>
                  {q.hint && <div style={{ fontSize: 12, color: 'var(--text-3)', marginBottom: 12, fontStyle: 'italic' }}>{q.hint}</div>}
                  <div style={{ display: 'flex', gap: 8 }}>
                    <Link href={`/answer/${activePaper.id}?type=paper&question_index=${i}&marks=${q.marks || 10}&question=${encodeURIComponent(q.question_text)}`}
                      style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                      🎙️ Voice
                    </Link>
                    <Link href={`/answer/${activePaper.id}?type=paper&question_index=${i}&marks=${q.marks || 10}&mode=upload&question=${encodeURIComponent(q.question_text)}`}
                      style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                      📷 Upload
                    </Link>
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}

      </div>
    </div>
  )
}
'@
Write-Host "Created: app\papers\page.jsx" -ForegroundColor Green

Write-Host ""
Write-Host "All pages created successfully!" -ForegroundColor Cyan
Write-Host ""
Write-Host "Restart your frontend server:" -ForegroundColor Yellow
Write-Host "npm run dev" -ForegroundColor White
