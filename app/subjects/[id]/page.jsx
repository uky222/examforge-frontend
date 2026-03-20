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
      Promise.all([topicsApi.getAll(id), pyqsApi.getAll(id)])
        .then(([t, p]) => {
          setTopics(t)
          setPyqs(p)
          if (t.length > 0) setActiveTopic(t[0])
        })
        .catch(console.error)
        .finally(() => setFetching(false))
    }
  }, [user, id])

  if (loading || !user) return null

  const units = [...new Set(topics.map(t => t.unit))].filter(Boolean)
  const topicsByUnit = units.reduce((acc, unit) => {
    acc[unit] = topics.filter(t => t.unit === unit)
    return acc
  }, {})
  const uncat = topics.filter(t => !t.unit)
  if (uncat.length > 0) topicsByUnit['Uncategorized'] = uncat

  const done = topics.filter(t => t.status === 'done').length
  const pct  = topics.length > 0 ? Math.round((done / topics.length) * 100) : 0
  const activePyqs = activeTopic ? pyqs.filter(p => p.topic_id === activeTopic.id) : []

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
      alert(result.topics_created + ' topics extracted!')
    } catch (err) { alert('Error: ' + err.message) }
    finally { setParsing(false) }
  }

  const handleStatusToggle = async (topic) => {
    const next = topic.status === 'done' ? 'not_started' : 'done'
    try {
      await topicsApi.updateStatus(topic.id, next)
      setTopics(prev => prev.map(t => t.id === topic.id ? { ...t, status: next } : t))
      if (activeTopic?.id === topic.id) setActiveTopic(prev => ({ ...prev, status: next }))
    } catch (err) { alert('Error: ' + err.message) }
  }

  const handlePyqUpload = async (e) => {
    const file = e.target.files[0]
    if (!file) return
    setUploading(true)
    try {
      const result = await pyqsApi.upload(id, file)
      const fresh = await pyqsApi.getAll(id)
      setPyqs(fresh)
      alert(result.inserted + ' PYQs extracted!')
    } catch (err) { alert('Error: ' + err.message) }
    finally { setUploading(false) }
  }

  const wColor = w => w === 'high' ? 'var(--red)' : w === 'medium' ? 'var(--amber)' : 'var(--text-3)'
  const wText  = w => w === 'high' ? 'HIGH' : w === 'medium' ? 'MED' : 'LOW'

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column' }}>

        <div style={{ background: 'var(--surface)', borderBottom: '1px solid var(--border)', padding: '0 32px', height: 52, display: 'flex', alignItems: 'center', gap: 16, position: 'sticky', top: 0, zIndex: 10 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, color: 'var(--text-3)' }}>
            <Link href="/dashboard" style={{ color: 'var(--text-3)', textDecoration: 'none' }}>Dashboard</Link>
            <span>›</span>
            <span style={{ color: 'var(--text)', fontWeight: 500 }}>Topics</span>
          </div>
          <div style={{ marginLeft: 'auto', display: 'flex', gap: 10 }}>
            <button onClick={() => setShowSyllabusBox(!showSyllabusBox)}
              style={{ padding: '6px 12px', border: '1px solid var(--border)', borderRadius: 7, background: 'white', fontFamily: 'var(--font-sans)', fontSize: 12.5, color: 'var(--text-2)', cursor: 'pointer' }}>
              📋 Parse Syllabus
            </button>
            <label style={{ padding: '6px 12px', border: '1px solid var(--border)', borderRadius: 7, background: 'white', fontFamily: 'var(--font-sans)', fontSize: 12.5, color: 'var(--text-2)', cursor: 'pointer' }}>
              {uploading ? 'Uploading…' : '📄 Upload PYQs'}
              <input type="file" accept=".pdf" style={{ display: 'none' }} onChange={handlePyqUpload} />
            </label>
          </div>
        </div>

        {showSyllabusBox && (
          <div style={{ background: 'var(--accent-soft)', borderBottom: '1px solid var(--border)', padding: '16px 32px', display: 'flex', gap: 12 }}>
            <textarea value={syllabusText} onChange={e => setSyllabusText(e.target.value)}
              placeholder="Paste your full syllabus here… AI will extract all topics automatically."
              style={{ flex: 1, minHeight: 80, padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, outline: 'none', resize: 'vertical' }} />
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
          <div style={{ width: 300, background: 'var(--surface)', borderRight: '1px solid var(--border)', overflowY: 'auto', flexShrink: 0 }}>
            <div style={{ padding: '20px 20px 14px', borderBottom: '1px solid var(--border)', position: 'sticky', top: 0, background: 'var(--surface)', zIndex: 5 }}>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 17, fontWeight: 400, marginBottom: 10 }}>Topics</div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <div style={{ flex: 1, height: 3, background: 'var(--bg)', borderRadius: 100, overflow: 'hidden' }}>
                  <div style={{ height: '100%', background: 'var(--accent)', borderRadius: 100, width: pct + '%' }} />
                </div>
                <span style={{ fontSize: 11.5, fontWeight: 500, color: 'var(--text-2)' }}>{pct}%</span>
              </div>
            </div>

            {fetching ? (
              <div style={{ padding: 20, fontSize: 13, color: 'var(--text-3)' }}>Loading topics…</div>
            ) : topics.length === 0 ? (
              <div style={{ padding: 20, fontSize: 13, color: 'var(--text-3)', textAlign: 'center' }}>
                <div style={{ marginBottom: 8 }}>No topics yet.</div>
                <div>Click "Parse Syllabus" above to extract topics from your syllabus.</div>
              </div>
            ) : (
              Object.entries(topicsByUnit).map(([unit, unitTopics]) => (
                <div key={unit}>
                  <div style={{ fontSize: 10, fontWeight: 500, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', padding: '12px 20px 4px' }}>{unit}</div>
                  {unitTopics.map(topic => (
                    <div key={topic.id} onClick={() => setActiveTopic(topic)}
                      style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '9px 20px', cursor: 'pointer', background: activeTopic?.id === topic.id ? 'var(--accent-soft)' : 'transparent', borderLeft: activeTopic?.id === topic.id ? '2px solid var(--accent)' : '2px solid transparent' }}>
                      <div onClick={e => { e.stopPropagation(); handleStatusToggle(topic) }}
                        style={{ width: 16, height: 16, borderRadius: '50%', border: '1.5px solid ' + (topic.status === 'done' ? 'var(--green)' : 'var(--border-dark)'), background: topic.status === 'done' ? 'var(--green)' : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0, cursor: 'pointer' }}>
                        {topic.status === 'done' && <svg width="8" height="8" fill="none" viewBox="0 0 24 24" stroke="white" strokeWidth="3"><path d="M20 6L9 17l-5-5"/></svg>}
                      </div>
                      <div style={{ flex: 1, fontSize: 13, color: activeTopic?.id === topic.id ? 'var(--accent)' : 'var(--text)', fontWeight: activeTopic?.id === topic.id ? 500 : 400, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{topic.name}</div>
                      <span style={{ fontSize: 10, fontWeight: 600, padding: '2px 6px', borderRadius: 4, background: wColor(topic.weightage) + '20', color: wColor(topic.weightage), flexShrink: 0 }}>{wText(topic.weightage)}</span>
                    </div>
                  ))}
                </div>
              ))
            )}
          </div>

          <div style={{ flex: 1, overflowY: 'auto', padding: '28px 36px', background: 'var(--bg)' }}>
            {!activeTopic ? (
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100%', color: 'var(--text-3)', fontSize: 13 }}>
                Select a topic from the left to view details
              </div>
            ) : (
              <>
                <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 24 }}>
                  <div>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 24, fontWeight: 400, letterSpacing: '-0.4px', marginBottom: 8 }}>{activeTopic.name}</div>
                    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                      <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: wColor(activeTopic.weightage) + '20', color: wColor(activeTopic.weightage), border: '1px solid ' + wColor(activeTopic.weightage) + '40' }}>
                        {(activeTopic.weightage || 'medium').toUpperCase()} WEIGHTAGE
                      </span>
                      {activeTopic.pyq_count > 0 && (
                        <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)', border: '1px solid #C5D2F8' }}>
                          Asked {activeTopic.pyq_count}x in PYQs
                        </span>
                      )}
                    </div>
                  </div>
                  <button onClick={() => handleStatusToggle(activeTopic)}
                    style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '8px 16px', border: '1.5px solid ' + (activeTopic.status === 'done' ? 'var(--green)' : 'var(--border)'), borderRadius: 8, background: activeTopic.status === 'done' ? 'var(--green-soft)' : 'white', color: activeTopic.status === 'done' ? 'var(--green)' : 'var(--text-2)', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: 'pointer' }}>
                    {activeTopic.status === 'done' ? '✓ Done' : 'Mark as done'}
                  </button>
                </div>

                {activeTopic.videos && activeTopic.videos.length > 0 && (
                  <div style={{ marginBottom: 28 }}>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400, marginBottom: 12 }}>Top Videos</div>
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 12 }}>
                      {activeTopic.videos.sort((a, b) => a.rank - b.rank).map(v => (
                        <a key={v.id} href={'https://youtube.com/watch?v=' + v.youtube_id} target="_blank" rel="noreferrer" style={{ textDecoration: 'none' }}>
                          <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, overflow: 'hidden' }}>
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

                <div>
                  <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400, marginBottom: 12 }}>
                    PYQ Questions {activePyqs.length > 0 && '(' + activePyqs.length + ')'}
                  </div>
                  {activePyqs.length === 0 ? (
                    <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: 24, textAlign: 'center', color: 'var(--text-3)', fontSize: 13 }}>
                      No PYQs for this topic yet. Upload a PYQ PDF above to extract questions.
                    </div>
                  ) : (
                    <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                      {activePyqs.map(q => {
                        const last = q.attempts?.[0]
                        const scored = last ? last.score + '/' + q.marks : null
                        return (
                          <div key={q.id} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: '16px 18px' }}>
                            <div style={{ display: 'flex', gap: 8, marginBottom: 8, flexWrap: 'wrap' }}>
                              {q.year && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)' }}>{q.year}</span>}
                              {q.marks && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>{q.marks} marks</span>}
                            </div>
                            <div style={{ fontSize: 13.5, color: 'var(--text)', lineHeight: 1.55, marginBottom: 12 }}>{q.question_text}</div>
                            <div style={{ display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' }}>
                              <Link href={'/answer/' + q.id + '?type=pyq&marks=' + (q.marks || 10) + '&question=' + encodeURIComponent(q.question_text)}
                                style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                🎙️ Voice
                              </Link>
                              <Link href={'/answer/' + q.id + '?type=pyq&marks=' + (q.marks || 10) + '&mode=upload&question=' + encodeURIComponent(q.question_text)}
                                style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                📷 Upload
                              </Link>
                              <Link href={'/answer/' + q.id + '?type=pyq&marks=' + (q.marks || 10) + '&mode=typed&question=' + encodeURIComponent(q.question_text)}
                                style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--amber)', background: 'var(--amber-soft)', color: 'var(--amber)', fontSize: 12.5, textDecoration: 'none' }}>
                                ⌨️ Type
                              </Link>
                              {scored && (
                                <span style={{ marginLeft: 'auto', fontSize: 12, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: last.score / q.marks >= 0.7 ? 'var(--green-soft)' : last.score / q.marks >= 0.4 ? 'var(--amber-soft)' : 'var(--red-soft)', color: last.score / q.marks >= 0.7 ? 'var(--green)' : last.score / q.marks >= 0.4 ? 'var(--amber)' : 'var(--red)' }}>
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
