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
