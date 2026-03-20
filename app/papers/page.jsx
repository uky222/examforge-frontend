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
                    <Link href={`/answer/${activePaper.id}?type=paper&question_index=${i}&marks=${q.marks || 10}&mode=typed&question=${encodeURIComponent(q.question_text)}`}
                      style={{ display: 'flex', alignItems: 'center', gap: 5, padding: '7px 13px', borderRadius: 7, border: '1px solid var(--amber)', background: 'var(--amber-soft)', color: 'var(--amber)', fontSize: 12.5, textDecoration: 'none', fontWeight: 500 }}>
                      ⌨️ Type Answer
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
