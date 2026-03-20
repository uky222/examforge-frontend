'use client'
import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'
import { subjects as subjectsApi, topics as topicsApi, pyqs as pyqsApi, notes as notesApi } from '@/lib/api'
import Sidebar from '@/components/layout/Sidebar'
import Link from 'next/link'

export default function NotesPage() {
  const { user, loading } = useAuth()
  const router = useRouter()

  const [subjects, setSubjects] = useState([])
  const [activeSubject, setActiveSubject] = useState(null)
  const [topics, setTopics] = useState([])
  const [pyqs, setPyqs] = useState([])
  const [activeTopic, setActiveTopic] = useState(null)
  const [insights, setInsights] = useState(null)
  const [notesList, setNotesList] = useState([])
  const [uploading, setUploading] = useState(false)
  const [uploadingPyqs, setUploadingPyqs] = useState(false)
  const [generating, setGenerating] = useState(false)
  const [fetching, setFetching] = useState(true)

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  // Load subjects on mount
  useEffect(() => {
    if (!user) return
    subjectsApi.getAll().then(subs => {
      setSubjects(subs)
      if (subs.length > 0) setActiveSubject(subs[0])
    }).catch(console.error).finally(() => setFetching(false))
  }, [user])

  // Load topics + notes + pyqs when subject changes
  useEffect(() => {
    if (!activeSubject) return
    setTopics([])
    setPyqs([])
    setActiveTopic(null)
    setInsights(null)

    Promise.all([
      topicsApi.getAll(activeSubject.id),
      pyqsApi.getAll(activeSubject.id),
      notesApi.getAll(activeSubject.id)
    ]).then(([t, p, n]) => {
      setTopics(t)
      setPyqs(p)
      setNotesList(n)
      if (t.length > 0) setActiveTopic(t[0])
    }).catch(console.error)
  }, [activeSubject])

  // Load insights when topic changes
  useEffect(() => {
    if (!activeTopic) return
    setInsights(null)
    notesApi.getInsights(activeTopic.id).then(setInsights).catch(() => setInsights(null))
  }, [activeTopic])

  if (loading || !user) return null

  // Group topics by unit — same as subject page
  const units = [...new Set(topics.map(t => t.unit))].filter(Boolean)
  const topicsByUnit = units.reduce((acc, unit) => {
    acc[unit] = topics.filter(t => t.unit === unit)
    return acc
  }, {})
  const uncat = topics.filter(t => !t.unit)
  if (uncat.length > 0) topicsByUnit['Uncategorized'] = uncat

  const done = topics.filter(t => t.status === 'done').length
  const pct  = topics.length > 0 ? Math.round((done / topics.length) * 100) : 0

  // PYQs for active topic
  const activePyqs = activeTopic ? pyqs.filter(p => p.topic_id === activeTopic.id) : []

  const wColor = w => w === 'high' ? 'var(--red)' : w === 'medium' ? 'var(--amber)' : 'var(--text-3)'
  const wText  = w => w === 'high' ? 'HIGH' : w === 'medium' ? 'MED' : 'LOW'

  const handleNotesUpload = async (e) => {
    const file = e.target.files[0]
    if (!file || !activeSubject) return
    setUploading(true)
    try {
      const result = await notesApi.upload(activeSubject.id, file)
      if (result.error) return alert('Error: ' + result.error)
      const fresh = await notesApi.getAll(activeSubject.id)
      setNotesList(fresh)
      alert(result.message || 'Notes uploaded! AI is generating insights in the background.')
    } catch (err) { alert('Upload failed: ' + err.message) }
    finally { setUploading(false) }
  }

  const handlePyqUpload = async (e) => {
    const file = e.target.files[0]
    if (!file || !activeSubject) return
    setUploadingPyqs(true)
    try {
      const result = await pyqsApi.upload(activeSubject.id, file)
      const fresh = await pyqsApi.getAll(activeSubject.id)
      setPyqs(fresh)
      alert((result.inserted || 0) + ' PYQs extracted!')
    } catch (err) { alert('Upload failed: ' + err.message) }
    finally { setUploadingPyqs(false) }
  }

  const handleGenerateInsights = async () => {
    if (!activeTopic || !activeSubject) return
    setGenerating(true)
    try {
      const result = await notesApi.generateInsights({ topic_id: activeTopic.id, subject_id: activeSubject.id })
      if (result.error) return alert('Error: ' + result.error)
      setInsights(result)
    } catch (err) { alert('Failed: ' + err.message) }
    finally { setGenerating(false) }
  }

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column', height: '100vh', overflow: 'hidden' }}>

        {/* Topbar */}
        <div style={{ background: 'var(--surface)', borderBottom: '1px solid var(--border)', padding: '0 32px', height: 52, display: 'flex', alignItems: 'center', gap: 12, flexShrink: 0, position: 'sticky', top: 0, zIndex: 10 }}>
          <span style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400 }}>Notes & Insights</span>

          {/* Subject selector */}
          <select value={activeSubject?.id || ''} onChange={e => setActiveSubject(subjects.find(s => s.id === e.target.value))}
            style={{ padding: '6px 12px', border: '1px solid var(--border)', borderRadius: 7, fontFamily: 'var(--font-sans)', fontSize: 13, outline: 'none', background: 'white', color: 'var(--text)' }}>
            {subjects.map(s => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>

          {notesList.length > 0 && (
            <span style={{ fontSize: 11.5, color: 'var(--green)', background: 'var(--green-soft)', padding: '3px 9px', borderRadius: 100, border: '1px solid #C6E8D4' }}>
              ✓ {notesList.length} note{notesList.length > 1 ? 's' : ''} uploaded
            </span>
          )}

          <div style={{ marginLeft: 'auto', display: 'flex', gap: 10 }}>
            {/* Upload PYQs */}
            <label style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '6px 12px', border: '1px solid var(--border)', borderRadius: 7, background: 'white', fontFamily: 'var(--font-sans)', fontSize: 12.5, color: 'var(--text-2)', cursor: 'pointer' }}>
              {uploadingPyqs ? 'Uploading…' : '📄 Upload PYQs'}
              <input type="file" accept=".pdf" style={{ display: 'none' }} onChange={handlePyqUpload} />
            </label>

            {/* Upload Notes */}
            <label style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '6px 14px', background: 'var(--text)', color: 'white', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: 'pointer' }}>
              {uploading ? '⏳ Uploading…' : '📝 Upload Notes PDF'}
              <input type="file" accept=".pdf" style={{ display: 'none' }} onChange={handleNotesUpload} />
            </label>
          </div>
        </div>

        <div style={{ display: 'flex', flex: 1, overflow: 'hidden' }}>

          {/* Topic list panel — fixed with own scrollbar, same UI as subject page */}
          <div style={{ width: 300, background: 'var(--surface)', borderRight: '1px solid var(--border)', display: 'flex', flexDirection: 'column', flexShrink: 0, height: '100%' }}>

            {/* Progress header */}
            <div style={{ padding: '20px 20px 14px', borderBottom: '1px solid var(--border)', flexShrink: 0 }}>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 17, fontWeight: 400, marginBottom: 10 }}>Topics</div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <div style={{ flex: 1, height: 3, background: 'var(--bg)', borderRadius: 100, overflow: 'hidden' }}>
                  <div style={{ height: '100%', background: 'var(--accent)', borderRadius: 100, width: pct + '%' }} />
                </div>
                <span style={{ fontSize: 11.5, fontWeight: 500, color: 'var(--text-2)' }}>{pct}%</span>
              </div>
            </div>

            {/* Scrollable topic list */}
            <div style={{ overflowY: 'auto', flex: 1 }}>
              {fetching ? (
                <div style={{ padding: 20, fontSize: 13, color: 'var(--text-3)' }}>Loading topics…</div>
              ) : topics.length === 0 ? (
                <div style={{ padding: 20, fontSize: 13, color: 'var(--text-3)', textAlign: 'center' }}>
                  No topics yet. Parse a syllabus from the subject page first.
                </div>
              ) : (
                Object.entries(topicsByUnit).map(([unit, unitTopics]) => (
                  <div key={unit}>
                    <div style={{ fontSize: 10, fontWeight: 500, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', padding: '12px 20px 4px' }}>{unit}</div>
                    {unitTopics.map(topic => {
                      const topicPyqCount = pyqs.filter(p => p.topic_id === topic.id).length
                      return (
                        <div key={topic.id} onClick={() => setActiveTopic(topic)}
                          style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '9px 20px', cursor: 'pointer', background: activeTopic?.id === topic.id ? 'var(--accent-soft)' : 'transparent', borderLeft: activeTopic?.id === topic.id ? '2px solid var(--accent)' : '2px solid transparent' }}>

                          {/* Status circle — same as subject page */}
                          <div style={{ width: 16, height: 16, borderRadius: '50%', border: '1.5px solid ' + (topic.status === 'done' ? 'var(--green)' : 'var(--border-dark)'), background: topic.status === 'done' ? 'var(--green)' : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                            {topic.status === 'done' && <svg width="8" height="8" fill="none" viewBox="0 0 24 24" stroke="white" strokeWidth="3"><path d="M20 6L9 17l-5-5"/></svg>}
                          </div>

                          {/* Topic name */}
                          <div style={{ flex: 1, minWidth: 0 }}>
                            <div style={{ fontSize: 13, color: activeTopic?.id === topic.id ? 'var(--accent)' : 'var(--text)', fontWeight: activeTopic?.id === topic.id ? 500 : 400, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{topic.name}</div>
                            {topicPyqCount > 0 && <div style={{ fontSize: 10.5, color: 'var(--accent)', marginTop: 1 }}>{topicPyqCount} PYQ{topicPyqCount > 1 ? 's' : ''}</div>}
                          </div>

                          {/* Weightage badge */}
                          <span style={{ fontSize: 10, fontWeight: 600, padding: '2px 6px', borderRadius: 4, background: wColor(topic.weightage) + '20', color: wColor(topic.weightage), flexShrink: 0 }}>
                            {wText(topic.weightage)}
                          </span>
                        </div>
                      )
                    })}
                  </div>
                ))
              )}

              {/* Uploaded notes files */}
              {notesList.length > 0 && (
                <div style={{ borderTop: '1px solid var(--border)', padding: '12px 20px 8px', background: 'var(--green-soft)' }}>
                  <div style={{ fontSize: 10, fontWeight: 600, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--green)', marginBottom: 8 }}>
                    📄 {notesList.length} file{notesList.length > 1 ? 's' : ''} uploaded
                  </div>
                  {notesList.map(n => (
                    <div key={n.id} style={{ display: 'flex', alignItems: 'center', gap: 8, padding: '5px 0', borderBottom: '1px solid #C6E8D4' }}>
                      <span style={{ fontSize: 12, color: 'var(--green)', flex: 1, whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>{n.file_name}</span>
                      <span onClick={() => notesApi.delete(n.id).then(() => setNotesList(l => l.filter(x => x.id !== n.id)))}
                        style={{ fontSize: 11, color: 'var(--red)', cursor: 'pointer', flexShrink: 0 }}>✕</span>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </div>

          {/* Insights panel — fixed with own scrollbar */}
          <div style={{ flex: 1, overflowY: 'auto', padding: '28px 36px', background: 'var(--bg)', height: '100%' }}>
            {!activeTopic ? (
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100%', color: 'var(--text-3)', fontSize: 13 }}>
                Select a topic from the left to view AI insights
              </div>
            ) : (
              <>
                {/* Topic header */}
                <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 24 }}>
                  <div>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 24, fontWeight: 400, letterSpacing: '-0.4px', marginBottom: 8 }}>{activeTopic.name}</div>
                    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                      <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: wColor(activeTopic.weightage) + '20', color: wColor(activeTopic.weightage), border: '1px solid ' + wColor(activeTopic.weightage) + '40' }}>
                        {(activeTopic.weightage || 'medium').toUpperCase()} WEIGHTAGE
                      </span>
                      {activePyqs.length > 0 && (
                        <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)', border: '1px solid #C5D2F8' }}>
                          {activePyqs.length} PYQ{activePyqs.length > 1 ? 's' : ''} available
                        </span>
                      )}
                    </div>
                  </div>
                  <button onClick={handleGenerateInsights} disabled={generating || notesList.length === 0}
                    style={{ display: 'flex', alignItems: 'center', gap: 6, padding: '8px 16px', background: generating ? 'var(--accent)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: generating || notesList.length === 0 ? 'not-allowed' : 'pointer', opacity: notesList.length === 0 ? 0.5 : 1 }}>
                    {generating ? '⏳ Generating…' : '✨ Generate Insights'}
                  </button>
                </div>

                {/* No notes uploaded yet */}
                {notesList.length === 0 ? (
                  <div style={{ background: 'var(--amber-soft)', border: '1px solid #F5DFB8', borderRadius: 12, padding: '20px 24px', fontSize: 13, color: 'var(--amber)' }}>
                    ⚠️ Upload a Notes PDF using the button above to generate AI insights for each topic.
                  </div>
                ) : !insights || (!insights.summary && (!insights.key_points || insights.key_points.length === 0)) ? (
                  <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '32px', textAlign: 'center' }}>
                    <div style={{ fontSize: 32, marginBottom: 12 }}>🧠</div>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, color: 'var(--text)', marginBottom: 8 }}>No insights yet for this topic</div>
                    <div style={{ fontSize: 13, color: 'var(--text-3)', marginBottom: 16 }}>Click "Generate Insights" to get AI-powered summary, key points, and visual outline.</div>
                    <button onClick={handleGenerateInsights} disabled={generating}
                      style={{ padding: '10px 20px', background: 'var(--text)', color: 'white', border: 'none', borderRadius: 8, cursor: 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500 }}>
                      {generating ? '⏳ Generating…' : '✨ Generate Insights Now'}
                    </button>
                  </div>
                ) : (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>

                    {/* Summary */}
                    {insights.summary && (
                      <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '20px 22px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 12 }}>
                          <span style={{ fontSize: 18 }}>📝</span>
                          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400 }}>Summary</div>
                        </div>
                        <div style={{ fontSize: 14, color: 'var(--text)', lineHeight: 1.75 }}>{insights.summary}</div>
                      </div>
                    )}

                    {/* Key Points */}
                    {insights.key_points && insights.key_points.length > 0 && (
                      <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '20px 22px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 14 }}>
                          <span style={{ fontSize: 18 }}>🔑</span>
                          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400 }}>Key Points</div>
                        </div>
                        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                          {insights.key_points.map((point, i) => (
                            <div key={i} style={{ display: 'flex', gap: 10, padding: '10px 14px', background: 'var(--accent-soft)', borderRadius: 8, fontSize: 13.5, color: 'var(--text)', lineHeight: 1.55 }}>
                              <span style={{ fontFamily: 'var(--font-serif)', fontSize: 14, fontWeight: 400, color: 'var(--accent)', flexShrink: 0, marginTop: 1 }}>{i + 1}.</span>
                              {point}
                            </div>
                          ))}
                        </div>
                      </div>
                    )}

                    {/* Visual Outline */}
                    {insights.visual_outline && (
                      <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '20px 22px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 14 }}>
                          <span style={{ fontSize: 18 }}>🗺️</span>
                          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400 }}>Visual Outline</div>
                        </div>
                        <pre style={{ fontFamily: 'var(--font-sans)', fontSize: 13, color: 'var(--text)', lineHeight: 1.8, whiteSpace: 'pre-wrap', background: 'var(--bg)', padding: '16px', borderRadius: 8, border: '1px solid var(--border)', overflowX: 'auto' }}>
                          {insights.visual_outline}
                        </pre>
                      </div>
                    )}

                    {/* PYQs for this topic */}
                    {activePyqs.length > 0 && (
                      <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, padding: '20px 22px' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 14 }}>
                          <span style={{ fontSize: 18 }}>📋</span>
                          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400 }}>PYQ Questions ({activePyqs.length})</div>
                        </div>
                        <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                          {activePyqs.map(q => (
                            <div key={q.id} style={{ padding: '14px 16px', background: 'var(--bg)', borderRadius: 10, border: '1px solid var(--border)' }}>
                              <div style={{ display: 'flex', gap: 8, marginBottom: 8, flexWrap: 'wrap' }}>
                                {q.year && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)' }}>{q.year}</span>}
                                {q.marks && <span style={{ fontSize: 10.5, fontWeight: 500, padding: '2px 8px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>{q.marks} marks</span>}
                              </div>
                              <div style={{ fontSize: 13.5, color: 'var(--text)', lineHeight: 1.55, marginBottom: 10 }}>{q.question_text}</div>
                              <div style={{ display: 'flex', gap: 8 }}>
                                <a href={'/answer/' + q.id + '?type=pyq&marks=' + (q.marks || 10) + '&question=' + encodeURIComponent(q.question_text)}
                                  style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '5px 11px', borderRadius: 7, border: '1px solid var(--border)', background: 'white', color: 'var(--text-2)', fontSize: 12, textDecoration: 'none' }}>
                                  🎙️ Voice
                                </a>
                                <a href={'/answer/' + q.id + '?type=pyq&marks=' + (q.marks || 10) + '&mode=upload&question=' + encodeURIComponent(q.question_text)}
                                  style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '5px 11px', borderRadius: 7, border: '1px solid var(--border)', background: 'white', color: 'var(--text-2)', fontSize: 12, textDecoration: 'none' }}>
                                  📷 Upload
                                </a>
                                <a href={'/answer/' + q.id + '?type=pyq&marks=' + (q.marks || 10) + '&mode=typed&question=' + encodeURIComponent(q.question_text)}
                                  style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '5px 11px', borderRadius: 7, border: '1px solid var(--amber)', background: 'var(--amber-soft)', color: 'var(--amber)', fontSize: 12, textDecoration: 'none', fontWeight: 500 }}>
                                  ⌨️ Type
                                </a>
                              </div>
                            </div>
                          ))}
                        </div>
                      </div>
                    )}

                    {/* PYQ connection card */}
                    {activeTopic.pyq_count > 0 && activePyqs.length === 0 && (
                      <div style={{ background: 'var(--green-soft)', border: '1px solid #C6E8D4', borderRadius: 12, padding: '16px 20px', display: 'flex', gap: 12 }}>
                        <span style={{ fontSize: 18 }}>🎯</span>
                        <div>
                          <div style={{ fontSize: 13.5, fontWeight: 500, color: 'var(--green)', marginBottom: 3 }}>High exam importance</div>
                          <div style={{ fontSize: 13, color: '#2a6b45' }}>This topic has appeared {activeTopic.pyq_count} time{activeTopic.pyq_count > 1 ? 's' : ''} in previous year exams.</div>
                        </div>
                      </div>
                    )}

                    <div style={{ fontSize: 11.5, color: 'var(--text-3)', textAlign: 'right' }}>
                      Generated {new Date(insights.generated_at).toLocaleString()}
                      <span onClick={handleGenerateInsights} style={{ marginLeft: 12, color: 'var(--accent)', cursor: 'pointer', fontWeight: 500 }}>Regenerate</span>
                    </div>
                  </div>
                )}
              </>
            )}
          </div>
        </div>
      </div>
    </div>
  )
}
