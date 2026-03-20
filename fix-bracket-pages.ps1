# ============================================================
# ExamForge — Fix bracket folder files (subjects/[id] and answer/[id])
# Run this from: examforge-prod\frontend
# Usage: powershell -ExecutionPolicy Bypass -File fix-bracket-pages.ps1
# ============================================================

Write-Host "Fixing bracket folder pages..." -ForegroundColor Cyan

# Force create the directories (in case they weren't made)
New-Item -ItemType Directory -Force -Path "app\subjects\[id]"  | Out-Null
New-Item -ItemType Directory -Force -Path "app\answer\[id]"    | Out-Null

# ── app/subjects/[id]/page.jsx ─────────────────────────────
$subjectPage = @'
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
                <div>Click "Parse Syllabus" above.</div>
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
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100%', color: 'var(--text-3)', fontSize: 13 }}>Select a topic from the left</div>
            ) : (
              <>
                <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 24 }}>
                  <div>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 24, fontWeight: 400, letterSpacing: '-0.4px', marginBottom: 8 }}>{activeTopic.name}</div>
                    <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                      <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: wColor(activeTopic.weightage) + '20', color: wColor(activeTopic.weightage), border: '1px solid ' + wColor(activeTopic.weightage) + '40' }}>{(activeTopic.weightage || 'medium').toUpperCase()} WEIGHTAGE</span>
                      {activeTopic.pyq_count > 0 && <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)', border: '1px solid #C5D2F8' }}>Asked {activeTopic.pyq_count}x in PYQs</span>}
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
                  <div style={{ fontFamily: 'var(--font-serif)', fontSize: 15, fontWeight: 400, marginBottom: 12 }}>PYQ Questions {activePyqs.length > 0 && '(' + activePyqs.length + ')'}</div>
                  {activePyqs.length === 0 ? (
                    <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: 24, textAlign: 'center', color: 'var(--text-3)', fontSize: 13 }}>
                      No PYQs for this topic yet. Upload a PYQ PDF to extract questions.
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
                            <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                              <Link href={'/answer/' + q.id + '?type=pyq&marks=' + q.marks + '&question=' + encodeURIComponent(q.question_text)}
                                style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                🎙️ Voice
                              </Link>
                              <Link href={'/answer/' + q.id + '?type=pyq&marks=' + q.marks + '&mode=upload&question=' + encodeURIComponent(q.question_text)}
                                style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '6px 12px', borderRadius: 7, border: '1px solid var(--border)', background: 'var(--bg)', color: 'var(--text-2)', fontSize: 12.5, textDecoration: 'none' }}>
                                📷 Upload
                              </Link>
                              {scored && (
                                <span style={{ marginLeft: 'auto', fontSize: 12, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: last.score / q.marks >= 0.7 ? 'var(--green-soft)' : last.score / q.marks >= 0.4 ? 'var(--amber-soft)' : 'var(--red-soft)', color: last.score / q.marks >= 0.7 ? 'var(--green)' : last.score / q.marks >= 0.4 ? 'var(--amber)' : 'var(--red)' }}>{scored}</span>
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
Set-Content -LiteralPath "app\subjects\[id]\page.jsx" -Value $subjectPage
Write-Host "Fixed: app\subjects\[id]\page.jsx" -ForegroundColor Green

# ── app/answer/[id]/page.jsx ───────────────────────────────
$answerPage = @'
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

  const [mode, setMode]             = useState(initMode)
  const [recording, setRecording]   = useState(false)
  const [audioBlob, setAudioBlob]   = useState(null)
  const [transcript, setTranscript] = useState('')
  const [imageFile, setImageFile]   = useState(null)
  const [imagePreview, setImagePreview] = useState(null)
  const [submitting, setSubmitting] = useState(false)
  const [result, setResult]         = useState(null)
  const [timer, setTimer]           = useState(0)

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
        setTranscript('Recording complete. Click "Evaluate my answer" to submit.')
      }
      mr.start()
      setRecording(true)
      setTimer(0)
      timerRef.current = setInterval(() => setTimer(t => t + 1), 1000)
    } catch (err) {
      alert('Microphone access denied. Please allow microphone in browser settings.')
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
    if (mode === 'voice' && !audioBlob) return alert('Please record your answer first')
    if (mode === 'upload' && !imageFile) return alert('Please upload an image first')
    setSubmitting(true)
    try {
      const data = { question_text: question, max_score: marks }
      if (type === 'pyq') data.pyq_id = id
      else { data.model_paper_id = id; data.question_index = 0 }
      const attempt = mode === 'voice'
        ? await attemptsApi.submitVoice(audioBlob, data)
        : await attemptsApi.submitUpload(imageFile, data)
      setResult(attempt)
    } catch (err) {
      alert('Evaluation failed: ' + err.message)
    } finally {
      setSubmitting(false)
    }
  }

  const fmt = s => Math.floor(s/60) + ':' + String(s%60).padStart(2,'0')
  const scoreColor = result ? result.score/result.max_score >= 0.7 ? 'var(--green)' : result.score/result.max_score >= 0.4 ? 'var(--amber)' : 'var(--red)' : 'var(--text)'
  const canSubmit = (mode === 'voice' && audioBlob) || (mode === 'upload' && imageFile)

  if (loading || !user) return null

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column' }}>

        <div style={{ background: 'var(--surface)', borderBottom: '1px solid var(--border)', padding: '0 32px', height: 52, display: 'flex', alignItems: 'center', position: 'sticky', top: 0, zIndex: 10 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 6, fontSize: 13, color: 'var(--text-3)' }}>
            <Link href={type === 'pyq' ? '/pyq-tracker' : '/papers'} style={{ color: 'var(--text-3)', textDecoration: 'none' }}>
              {type === 'pyq' ? 'PYQ Tracker' : 'Model Papers'}
            </Link>
            <span>›</span>
            <span style={{ color: 'var(--text)', fontWeight: 500 }}>Answer Question</span>
          </div>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 400px', flex: 1, minHeight: 'calc(100vh - 52px)' }}>

          <div style={{ padding: '32px 36px', borderRight: '1px solid var(--border)', overflowY: 'auto', background: 'var(--bg)' }}>

            <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 14, padding: '24px 28px', marginBottom: 24 }}>
              <div style={{ display: 'flex', gap: 8, marginBottom: 14, flexWrap: 'wrap' }}>
                <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)' }}>{type === 'pyq' ? 'PYQ' : 'Model Paper'}</span>
                <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>{marks} marks</span>
              </div>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 19, fontWeight: 400, lineHeight: 1.55, color: 'var(--text)', marginBottom: 14 }}>
                {question || 'No question text provided.'}
              </div>
            </div>

            <div style={{ display: 'flex', gap: 10, marginBottom: 20 }}>
              {[['voice','🎙️','Answer by Voice','Speak your answer'],['upload','📷','Upload Handwritten','Photo of your answer']].map(([m, icon, title, desc]) => (
                <div key={m} onClick={() => { setMode(m); setResult(null) }}
                  style={{ flex: 1, display: 'flex', alignItems: 'center', gap: 10, padding: '13px 16px', border: '1.5px solid ' + (mode===m ? (m==='voice' ? 'var(--green)' : 'var(--accent)') : 'var(--border)'), borderRadius: 12, background: mode===m ? (m==='voice' ? 'var(--green-soft)' : 'var(--accent-soft)') : 'var(--surface)', cursor: 'pointer' }}>
                  <div style={{ width: 36, height: 36, borderRadius: 10, background: 'white', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 18 }}>{icon}</div>
                  <div>
                    <div style={{ fontSize: 13.5, fontWeight: 500, color: mode===m ? (m==='voice' ? 'var(--green)' : 'var(--accent)') : 'var(--text)' }}>{title}</div>
                    <div style={{ fontSize: 11.5, color: 'var(--text-3)' }}>{desc}</div>
                  </div>
                </div>
              ))}
            </div>

            {mode === 'voice' && (
              <>
                <div style={{ background: recording ? '#FFF8F7' : 'var(--surface)', border: '1.5px solid ' + (recording ? 'var(--red)' : 'var(--border)'), borderRadius: 14, padding: '36px 28px', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 16, marginBottom: 16, textAlign: 'center' }}>
                  <button onClick={recording ? stopRecording : startRecording}
                    style={{ width: 72, height: 72, borderRadius: '50%', border: 'none', background: recording ? 'var(--red)' : 'var(--text)', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 28, boxShadow: '0 4px 20px ' + (recording ? 'rgba(217,79,61,0.4)' : 'rgba(28,27,24,0.25)') }}>
                    {recording ? '⏹️' : '🎙️'}
                  </button>
                  {recording && <div style={{ fontFamily: 'var(--font-serif)', fontSize: 22, fontWeight: 300, color: 'var(--red)', letterSpacing: 2 }}>{fmt(timer)}</div>}
                  <div style={{ fontSize: 14, fontWeight: 500, color: recording ? 'var(--red)' : audioBlob ? 'var(--green)' : 'var(--text-2)' }}>
                    {recording ? 'Recording… tap to stop' : audioBlob ? '✓ Recording complete — ready to evaluate' : 'Tap to start speaking your answer'}
                  </div>
                </div>
                {transcript && (
                  <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: '12px 14px', marginBottom: 16, fontSize: 13, color: 'var(--text-2)' }}>{transcript}</div>
                )}
              </>
            )}

            {mode === 'upload' && (
              !imagePreview ? (
                <label style={{ display: 'block', background: 'var(--surface)', border: '2px dashed var(--border-dark)', borderRadius: 14, padding: '44px 28px', textAlign: 'center', cursor: 'pointer', marginBottom: 16 }}>
                  <div style={{ fontSize: 36, marginBottom: 10 }}>📄</div>
                  <div style={{ fontSize: 15, fontWeight: 500, color: 'var(--text)', marginBottom: 4 }}>Drop your photo here</div>
                  <div style={{ fontSize: 12.5, color: 'var(--text-3)' }}>Click to browse · JPG, PNG accepted</div>
                  <input type="file" accept="image/*" style={{ display: 'none' }} onChange={handleImageUpload} />
                </label>
              ) : (
                <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 12, overflow: 'hidden', marginBottom: 16 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '10px 14px', background: 'var(--bg)', borderBottom: '1px solid var(--border)' }}>
                    <span style={{ fontSize: 13, fontWeight: 500, flex: 1 }}>{imageFile?.name}</span>
                    <button onClick={() => { setImageFile(null); setImagePreview(null) }} style={{ background: 'none', border: 'none', color: 'var(--red)', fontSize: 12, cursor: 'pointer' }}>Remove</button>
                  </div>
                  <img src={imagePreview} alt="Answer preview" style={{ width: '100%', maxHeight: 280, objectFit: 'contain', background: 'var(--bg)', display: 'block' }} />
                </div>
              )
            )}

            <div style={{ background: 'var(--amber-soft)', border: '1px solid #F5DFB8', borderRadius: 10, padding: '12px 16px', marginBottom: 16, display: 'flex', gap: 10 }}>
              <span>💡</span>
              <span style={{ fontSize: 12.5, color: 'var(--amber)' }}>Structure your answer: define → explain → example → analysis for full marks.</span>
            </div>

            <button onClick={handleSubmit} disabled={submitting || !canSubmit}
              style={{ width: '100%', padding: 14, background: submitting ? 'var(--accent)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 10, fontFamily: 'var(--font-sans)', fontSize: 14, fontWeight: 500, cursor: submitting || !canSubmit ? 'not-allowed' : 'pointer', opacity: !canSubmit ? 0.4 : 1 }}>
              {submitting ? '⏳ Evaluating…' : '✍️ Evaluate my answer'}
            </button>
          </div>

          <div style={{ background: 'var(--surface)', overflowY: 'auto', display: 'flex', flexDirection: 'column' }}>
            {!result && !submitting && (
              <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 14, padding: 40, textAlign: 'center' }}>
                <div style={{ width: 64, height: 64, borderRadius: 18, background: 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 28 }}>🧠</div>
                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18 }}>Evaluation will appear here</div>
                <div style={{ fontSize: 13, color: 'var(--text-3)', maxWidth: 260 }}>Answer the question then submit for AI evaluation.</div>
              </div>
            )}

            {submitting && (
              <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 16, padding: 40, textAlign: 'center' }}>
                <div style={{ fontSize: 40 }}>⏳</div>
                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18 }}>Evaluating your answer…</div>
                <div style={{ fontSize: 13, color: 'var(--text-3)' }}>AI is reading and scoring your response</div>
              </div>
            )}

            {result && (
              <div style={{ padding: 28 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 18, padding: '20px 22px', borderRadius: 14, marginBottom: 24, background: result.score/result.max_score >= 0.7 ? 'var(--green-soft)' : result.score/result.max_score >= 0.4 ? 'var(--amber-soft)' : 'var(--red-soft)', border: '1px solid ' + (result.score/result.max_score >= 0.7 ? '#C6E8D4' : result.score/result.max_score >= 0.4 ? '#F5DFB8' : '#F5C9C4') }}>
                  <div style={{ width: 70, height: 70, borderRadius: '50%', background: 'white', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 26, fontWeight: 400, color: scoreColor, lineHeight: 1 }}>{result.score}</div>
                    <div style={{ fontSize: 11, color: 'var(--text-3)' }}>out of {result.max_score}</div>
                  </div>
                  <div style={{ flex: 1 }}>
                    <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, color: scoreColor, marginBottom: 3 }}>
                      {result.score/result.max_score >= 0.7 ? 'Great answer' : result.score/result.max_score >= 0.4 ? 'Good attempt' : 'Needs improvement'}
                    </div>
                    <div style={{ fontSize: 12, color: 'var(--text-2)' }}>{result.feedback}</div>
                    <div style={{ height: 4, background: 'rgba(0,0,0,0.08)', borderRadius: 100, overflow: 'hidden', marginTop: 8 }}>
                      <div style={{ height: '100%', background: scoreColor, width: Math.round(result.score/result.max_score*100) + '%', borderRadius: 100 }} />
                    </div>
                  </div>
                </div>

                {result.correct_points?.length > 0 && (
                  <div style={{ marginBottom: 14 }}>
                    <div style={{ fontSize: 10.5, fontWeight: 600, letterSpacing: '0.07em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 7 }}>What you got right</div>
                    {result.correct_points.map((p, i) => (
                      <div key={i} style={{ display: 'flex', gap: 8, padding: '8px 12px', background: 'var(--green-soft)', border: '1px solid #C6E8D4', borderRadius: 8, marginBottom: 5, fontSize: 13, color: '#1e5c3a', lineHeight: 1.5 }}>
                        <div style={{ width: 6, height: 6, borderRadius: '50%', background: 'var(--green)', flexShrink: 0, marginTop: 5 }} />{p}
                      </div>
                    ))}
                  </div>
                )}

                {result.missing_points?.length > 0 && (
                  <div style={{ marginBottom: 14 }}>
                    <div style={{ fontSize: 10.5, fontWeight: 600, letterSpacing: '0.07em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 7 }}>What was missing</div>
                    {result.missing_points.map((p, i) => (
                      <div key={i} style={{ display: 'flex', gap: 8, padding: '8px 12px', background: 'var(--red-soft)', border: '1px solid #F5C9C4', borderRadius: 8, marginBottom: 5, fontSize: 13, color: '#a0382a', lineHeight: 1.5 }}>
                        <div style={{ width: 6, height: 6, borderRadius: '50%', background: 'var(--red)', flexShrink: 0, marginTop: 5 }} />{p}
                      </div>
                    ))}
                  </div>
                )}

                {result.model_answer && (
                  <div style={{ marginBottom: 18 }}>
                    <div style={{ fontSize: 10.5, fontWeight: 600, letterSpacing: '0.07em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 7 }}>Model answer</div>
                    <div style={{ background: 'var(--bg)', border: '1px solid var(--border)', borderRadius: 10, padding: '12px 14px', fontSize: 13, color: 'var(--text)', lineHeight: 1.7 }}>{result.model_answer}</div>
                  </div>
                )}

                <div style={{ display: 'flex', flexDirection: 'column', gap: 8, paddingTop: 14, borderTop: '1px solid var(--border)' }}>
                  <button onClick={() => { setResult(null); setAudioBlob(null); setTranscript(''); setImageFile(null); setImagePreview(null) }}
                    style={{ padding: 11, background: 'var(--text)', color: 'white', border: 'none', borderRadius: 9, fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500, cursor: 'pointer' }}>
                    🔄 Try again
                  </button>
                  <button onClick={() => router.back()}
                    style={{ padding: 11, background: 'var(--bg)', color: 'var(--text-2)', border: '1px solid var(--border)', borderRadius: 9, fontFamily: 'var(--font-sans)', fontSize: 13, cursor: 'pointer' }}>
                    ← Back
                  </button>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  )
}
'@
Set-Content -LiteralPath "app\answer\[id]\page.jsx" -Value $answerPage
Write-Host "Fixed: app\answer\[id]\page.jsx" -ForegroundColor Green

Write-Host ""
Write-Host "Both bracket pages fixed!" -ForegroundColor Cyan
Write-Host "Now restart your dev server: npm run dev" -ForegroundColor Yellow
