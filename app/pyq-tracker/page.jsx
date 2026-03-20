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
                                <Link href={`/answer/${q.id}?type=pyq&marks=${q.marks || 10}&mode=typed&question=${encodeURIComponent(q.question_text)}`}
                                  style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '7px 13px', borderRadius: 7, border: '1px solid var(--amber)', background: 'var(--amber-soft)', color: 'var(--amber)', fontSize: 12.5, textDecoration: 'none', fontWeight: 500 }}>
                                  ⌨️ {lastAttempt ? 'Re-type' : 'Type'} Answer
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
