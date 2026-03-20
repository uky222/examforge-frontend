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

  const mediaRef      = useRef(null)
  const chunksRef     = useRef([])
  const timerRef      = useRef(null)
  const isRecordingRef = useRef(false)

  useEffect(() => { if (!loading && !user) router.push('/login') }, [user, loading])

  const startRecording = async () => {
    try {
      const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition
      if (!SpeechRecognition) {
        alert('Please use Chrome browser for voice recording.')
        return
      }
      const recognition = new SpeechRecognition()
      recognition.continuous = true
      recognition.interimResults = true
      recognition.lang = 'en-IN'
      recognition.maxAlternatives = 1
      mediaRef.current = recognition

      let finalTranscript = ''

      recognition.onresult = (event) => {
        let interim = ''
        for (let i = event.resultIndex; i < event.results.length; i++) {
          if (event.results[i].isFinal) {
            finalTranscript += event.results[i][0].transcript + ' '
          } else {
            interim += event.results[i][0].transcript
          }
        }
        setTranscript(finalTranscript + interim)
        setAudioBlob(finalTranscript + interim)
      }

      recognition.onerror = (event) => {
        if (event.error === 'no-speech') return
        if (event.error === 'aborted') return
        console.error('Speech error:', event.error)
        isRecordingRef.current = false
        setRecording(false)
        clearInterval(timerRef.current)
      }

      recognition.onend = () => {
        if (isRecordingRef.current) {
          try { recognition.start() } catch {}
          return
        }
        if (finalTranscript.trim()) setAudioBlob(finalTranscript.trim())
      }

      recognition.start()
      isRecordingRef.current = true
      setRecording(true)
      setTranscript('')
      setTimer(0)
      timerRef.current = setInterval(() => setTimer(t => t + 1), 1000)
    } catch (err) {
      alert('Microphone access denied.')
    }
  }

  const stopRecording = () => {
    isRecordingRef.current = false
    clearInterval(timerRef.current)
    try { mediaRef.current?.abort() } catch { try { mediaRef.current?.stop() } catch {} }
    mediaRef.current = null
    setRecording(false)
    setAudioBlob(prev => prev || transcript || 'Answer recorded')
  }

  const handleImageUpload = (e) => {
    const file = e.target.files[0]
    if (!file) return
    setImageFile(file)
    const reader = new FileReader()
    reader.onload = ev => setImagePreview(ev.target.result)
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
        const text = transcript.trim()
        if (!text) return alert('No transcript captured. Please speak clearly.')
        data.transcript = text
        attempt = await attemptsApi.submitVoiceText(data)
      } else if (mode === 'typed') {
        const text = transcript.trim()
        if (!text) return alert('Please type your answer first.')
        data.transcript = text
        attempt = await attemptsApi.submitVoiceText(data)
      } else {
        if (!imageFile) return alert('Please upload an image first.')
        attempt = await attemptsApi.submitUpload(imageFile, data)
      }
      setResult(attempt)
    } catch (err) {
      alert('Evaluation failed: ' + err.message)
    } finally {
      setSubmitting(false)
    }
  }

  const fmt = s => Math.floor(s/60) + ':' + String(s%60).padStart(2,'0')

  const canSubmit =
    (mode === 'voice' && transcript.trim().length > 10) ||
    (mode === 'upload' && imageFile) ||
    (mode === 'typed' && transcript.trim().length >= 20)

  const scoreColor = result
    ? result.score/result.max_score >= 0.7 ? 'var(--green)'
    : result.score/result.max_score >= 0.4 ? 'var(--amber)'
    : 'var(--red)'
    : 'var(--text)'

  const resetAll = () => {
    setResult(null)
    setAudioBlob(null)
    setTranscript('')
    setImageFile(null)
    setImagePreview(null)
  }

  if (loading || !user) return null

  return (
    <div style={{ display: 'flex', minHeight: '100vh' }}>
      <Sidebar />
      <div style={{ marginLeft: 'var(--sidebar-w)', flex: 1, display: 'flex', flexDirection: 'column' }}>

        {/* Topbar */}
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

          {/* Left panel */}
          <div style={{ padding: '32px 36px', borderRight: '1px solid var(--border)', overflowY: 'auto', background: 'var(--bg)' }}>

            {/* Question card */}
            <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 14, padding: '24px 28px', marginBottom: 24 }}>
              <div style={{ display: 'flex', gap: 8, marginBottom: 14, flexWrap: 'wrap' }}>
                <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--accent-soft)', color: 'var(--accent)' }}>
                  {type === 'pyq' ? 'PYQ' : 'Model Paper'}
                </span>
                <span style={{ fontSize: 11, fontWeight: 500, padding: '3px 9px', borderRadius: 100, background: 'var(--amber-soft)', color: 'var(--amber)' }}>
                  {marks} marks
                </span>
              </div>
              <div style={{ fontFamily: 'var(--font-serif)', fontSize: 19, fontWeight: 400, lineHeight: 1.55, color: 'var(--text)' }}>
                {question || 'No question text provided.'}
              </div>
            </div>

            {/* Mode toggle — 3 options */}
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10, marginBottom: 20 }}>
              {[
                ['voice',  '🎙️', 'By Voice',      'Speak your answer',    'var(--green)',  'var(--green-soft)'],
                ['upload', '📷', 'Upload Image',   'Handwritten photo',    'var(--accent)', 'var(--accent-soft)'],
                ['typed',  '⌨️', 'Type Answer',    'Write your answer',    'var(--amber)',  'var(--amber-soft)']
              ].map(([m, icon, title, desc, col, bg]) => (
                <div key={m} onClick={() => { setMode(m); setResult(null); setTranscript(''); setAudioBlob(null) }}
                  style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '12px 14px', border: '1.5px solid ' + (mode === m ? col : 'var(--border)'), borderRadius: 12, background: mode === m ? bg : 'var(--surface)', cursor: 'pointer' }}>
                  <div style={{ width: 34, height: 34, borderRadius: 9, background: 'white', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 17, flexShrink: 0 }}>{icon}</div>
                  <div>
                    <div style={{ fontSize: 13, fontWeight: 500, color: mode === m ? col : 'var(--text)' }}>{title}</div>
                    <div style={{ fontSize: 11, color: 'var(--text-3)' }}>{desc}</div>
                  </div>
                </div>
              ))}
            </div>

            {/* Voice mode */}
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
                {transcript && !recording && (
                  <div style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderRadius: 10, padding: '12px 14px', marginBottom: 16, fontSize: 13, color: 'var(--text-2)', lineHeight: 1.6 }}>
                    <div style={{ fontSize: 10.5, fontWeight: 600, letterSpacing: '0.06em', textTransform: 'uppercase', color: 'var(--text-3)', marginBottom: 5 }}>Transcript</div>
                    {transcript}
                  </div>
                )}
              </>
            )}

            {/* Upload mode */}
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

            {/* Typed mode */}
            {mode === 'typed' && (
              <div style={{ marginBottom: 16 }}>
                <textarea
                  value={transcript}
                  onChange={e => { setTranscript(e.target.value); setAudioBlob(e.target.value) }}
                  placeholder="Type your answer here… Be as detailed as possible for accurate evaluation."
                  style={{ width: '100%', minHeight: 220, padding: '14px 16px', border: '1.5px solid var(--amber)', borderRadius: 12, fontFamily: 'var(--font-sans)', fontSize: 14, lineHeight: 1.7, outline: 'none', resize: 'vertical', color: 'var(--text)', background: 'var(--surface)', boxSizing: 'border-box' }}
                />
                <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 6 }}>
                  <span style={{ fontSize: 11.5, color: 'var(--text-3)' }}>Min. 20 characters for evaluation</span>
                  <span style={{ fontSize: 11.5, color: transcript.length >= 20 ? 'var(--green)' : 'var(--text-3)', fontWeight: 500 }}>{transcript.length} chars</span>
                </div>
              </div>
            )}

            {/* Tip */}
            <div style={{ background: 'var(--amber-soft)', border: '1px solid #F5DFB8', borderRadius: 10, padding: '12px 16px', marginBottom: 16, display: 'flex', gap: 10 }}>
              <span>💡</span>
              <span style={{ fontSize: 12.5, color: 'var(--amber)' }}>Structure: define → explain → give example → add analysis for full marks.</span>
            </div>

            {/* Submit */}
            <button onClick={handleSubmit} disabled={submitting || !canSubmit}
              style={{ width: '100%', padding: 14, background: submitting ? 'var(--accent)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 10, fontFamily: 'var(--font-sans)', fontSize: 14, fontWeight: 500, cursor: submitting || !canSubmit ? 'not-allowed' : 'pointer', opacity: !canSubmit ? 0.4 : 1 }}>
              {submitting ? '⏳ Evaluating…' : '✍️ Evaluate my answer'}
            </button>
          </div>

          {/* Right panel — result */}
          <div style={{ background: 'var(--surface)', overflowY: 'auto', display: 'flex', flexDirection: 'column' }}>
            {!result && !submitting && (
              <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 14, padding: 40, textAlign: 'center' }}>
                <div style={{ width: 64, height: 64, borderRadius: 18, background: 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 28 }}>🧠</div>
                <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18 }}>Evaluation will appear here</div>
                <div style={{ fontSize: 13, color: 'var(--text-3)', maxWidth: 260 }}>Answer the question using any mode, then submit for AI evaluation.</div>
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
                {/* Score card */}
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
                  <button onClick={resetAll}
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
