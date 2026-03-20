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
  const [showEditModal, setShowEditModal] = useState(false)
  const [editingSubject, setEditingSubject] = useState(null)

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
              {subjects.length === 0 ? 'Add your first subject to get started.' : subjects.length + ' subject' + (subjects.length > 1 ? 's' : '') + ' in prep' + (daysLeft ? '. Nearest exam in ' + daysLeft + ' days.' : '.')}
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
                <div style={{ height: '100%', background: 'white', borderRadius: 100, width: overallPct + '%' }} />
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
              const done  = s.topics?.filter(t => t.status === 'done').length || 0
              const total = s.topics?.length || 0
              const pct   = total > 0 ? Math.round((done / total) * 100) : 0
              const dl    = s.exam_date ? Math.ceil((new Date(s.exam_date) - new Date()) / 86400000) : null
              const urg   = dl !== null ? (dl <= 7 ? 'red' : dl <= 14 ? 'amber' : 'green') : 'accent'
              return (
                <div key={s.id} style={{ background: 'var(--surface)', border: '1px solid var(--border)', borderTop: '2px solid var(--' + (s.color || 'accent') + ')', borderRadius: 12, padding: 20, position: 'relative' }}>

                  {/* Edit button */}
                  <button
                    onClick={e => { e.preventDefault(); e.stopPropagation(); setEditingSubject(s); setShowEditModal(true) }}
                    style={{ position: 'absolute', top: 12, right: 12, width: 26, height: 26, borderRadius: 6, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', background: 'var(--bg)', border: '1px solid var(--border)', fontSize: 16, color: 'var(--text-3)', zIndex: 2 }}
                    title="Edit subject">
                    ⋯
                  </button>

                  {/* Card content — clickable */}
                  <Link href={'/subjects/' + s.id} style={{ textDecoration: 'none', display: 'block' }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 14, paddingRight: 32 }}>
                      <div style={{ fontFamily: 'var(--font-serif)', fontSize: 16, fontWeight: 400, color: 'var(--text)' }}>{s.name}</div>
                      {dl !== null && (
                        <span style={{ fontSize: 10.5, fontWeight: 500, padding: '3px 8px', borderRadius: 100, background: 'var(--' + urg + '-soft)', color: 'var(--' + urg + ')', height: 'fit-content' }}>
                          {dl}d left
                        </span>
                      )}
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
                      <div style={{ height: '100%', borderRadius: 100, background: 'var(--' + (s.color || 'accent') + ')', width: pct + '%' }} />
                    </div>

                    <div style={{ fontSize: 11.5, color: 'var(--text-3)' }}>
                      <strong style={{ color: 'var(--text-2)' }}>{done}/{total}</strong> topics done{s.pyqs?.length > 0 ? ' · ' + s.pyqs.length + ' PYQs' : ''}
                    </div>
                  </Link>
                </div>
              )
            })}

            {/* Add card */}
            <div onClick={() => setShowModal(true)}
              style={{ border: '1px dashed var(--border-dark)', borderRadius: 12, minHeight: 160, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 8, color: 'var(--text-3)', cursor: 'pointer', fontSize: 13.5 }}>
              + Add new subject
            </div>
          </div>
        )}

        {!fetching && subjects.length === 0 && (
          <div style={{ textAlign: 'center', padding: '60px 40px', color: 'var(--text-3)' }}>
            <div style={{ fontSize: 40, marginBottom: 12 }}>📚</div>
            <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, color: 'var(--text)', marginBottom: 8 }}>No subjects yet</div>
            <div style={{ fontSize: 13, marginBottom: 20 }}>Add your first subject and paste your syllabus to get started.</div>
            <button onClick={() => setShowModal(true)}
              style={{ padding: '10px 20px', background: 'var(--text)', color: 'white', border: 'none', borderRadius: 8, cursor: 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500 }}>
              + Add Subject
            </button>
          </div>
        )}

      </main>

      {showModal && (
        <AddModal
          onClose={() => setShowModal(false)}
          onCreated={s => { setSubjects(p => [...p, s]); setShowModal(false) }}
        />
      )}

      {showEditModal && editingSubject && (
        <EditModal
          subject={editingSubject}
          onClose={() => { setShowEditModal(false); setEditingSubject(null) }}
          onUpdated={updated => {
            setSubjects(prev => prev.map(s => s.id === updated.id ? { ...s, ...updated } : s))
            setShowEditModal(false)
            setEditingSubject(null)
          }}
          onDeleted={id => {
            setSubjects(prev => prev.filter(s => s.id !== id))
            setShowEditModal(false)
            setEditingSubject(null)
          }}
        />
      )}
    </div>
  )
}

// ── Add Subject Modal ──────────────────────────────────────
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
      <div style={{ background: 'var(--surface)', borderRadius: 14, padding: 28, width: '100%', maxWidth: 440, boxShadow: '0 20px 60px rgba(0,0,0,0.15)' }}>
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
              {['blue', 'red', 'green', 'amber'].map(c => (
                <div key={c} onClick={() => setForm({ ...form, color: c })}
                  style={{ width: 28, height: 28, borderRadius: '50%', background: 'var(--' + c + ')', cursor: 'pointer', border: form.color === c ? '3px solid var(--text)' : '3px solid transparent' }} />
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

// ── Edit Subject Modal ─────────────────────────────────────
function EditModal({ subject, onClose, onUpdated, onDeleted }) {
  const [form, setForm] = useState({
    name: subject.name || '',
    exam_date: subject.exam_date ? subject.exam_date.split('T')[0] : '',
    color: subject.color || 'blue'
  })
  const [loading, setLoading] = useState(false)
  const [deleting, setDeleting] = useState(false)
  const [error, setError] = useState('')
  const [confirmDelete, setConfirmDelete] = useState(false)

  const handleUpdate = async (e) => {
    e.preventDefault()
    setLoading(true)
    setError('')
    try {
      const updated = await subjectsApi.update(subject.id, form)
      onUpdated(updated)
    } catch (err) { setError(err.message) }
    finally { setLoading(false) }
  }

  const handleDelete = async () => {
    setDeleting(true)
    try {
      await subjectsApi.delete(subject.id)
      onDeleted(subject.id)
    } catch (err) { setError(err.message) }
    finally { setDeleting(false) }
  }

  return (
    <div style={{ position: 'fixed', inset: 0, background: 'rgba(0,0,0,0.4)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 200 }}>
      <div style={{ background: 'var(--surface)', borderRadius: 14, padding: 28, width: '100%', maxWidth: 440, boxShadow: '0 20px 60px rgba(0,0,0,0.15)' }}>

        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 20 }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18 }}>Edit subject</div>
          <button onClick={onClose} style={{ background: 'none', border: 'none', fontSize: 18, cursor: 'pointer', color: 'var(--text-3)' }}>✕</button>
        </div>

        {error && <div style={{ background: 'var(--red-soft)', borderRadius: 8, padding: '10px 14px', fontSize: 13, color: 'var(--red)', marginBottom: 16 }}>{error}</div>}

        <form onSubmit={handleUpdate}>
          <div style={{ marginBottom: 16 }}>
            <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>Subject name</label>
            <input required value={form.name} onChange={e => setForm({ ...form, name: e.target.value })}
              style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none' }} />
          </div>

          <div style={{ marginBottom: 16 }}>
            <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 6 }}>
              Exam date <span style={{ fontWeight: 400, color: 'var(--text-3)' }}>(optional)</span>
            </label>
            <input type="date" value={form.exam_date} onChange={e => setForm({ ...form, exam_date: e.target.value })}
              style={{ width: '100%', padding: '10px 13px', border: '1px solid var(--border)', borderRadius: 8, fontFamily: 'var(--font-sans)', fontSize: 13.5, outline: 'none' }} />
          </div>

          <div style={{ marginBottom: 24 }}>
            <label style={{ fontSize: 13, fontWeight: 500, display: 'block', marginBottom: 8 }}>Color</label>
            <div style={{ display: 'flex', gap: 8 }}>
              {['blue', 'red', 'green', 'amber'].map(c => (
                <div key={c} onClick={() => setForm({ ...form, color: c })}
                  style={{ width: 28, height: 28, borderRadius: '50%', background: 'var(--' + c + ')', cursor: 'pointer', border: form.color === c ? '3px solid var(--text)' : '3px solid transparent' }} />
              ))}
            </div>
          </div>

          <div style={{ display: 'flex', gap: 10, marginBottom: 14 }}>
            <button type="button" onClick={onClose}
              style={{ flex: 1, padding: 11, border: '1px solid var(--border)', borderRadius: 9, background: 'white', cursor: 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13 }}>
              Cancel
            </button>
            <button type="submit" disabled={loading}
              style={{ flex: 1, padding: 11, background: loading ? 'var(--text-3)' : 'var(--text)', color: 'white', border: 'none', borderRadius: 9, cursor: loading ? 'not-allowed' : 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500 }}>
              {loading ? 'Saving…' : 'Save changes'}
            </button>
          </div>
        </form>

        {/* Delete section */}
        <div style={{ borderTop: '1px solid var(--border)', paddingTop: 14 }}>
          {!confirmDelete ? (
            <button onClick={() => setConfirmDelete(true)}
              style={{ width: '100%', padding: 11, background: 'var(--red-soft)', color: 'var(--red)', border: '1px solid #F5C9C4', borderRadius: 9, cursor: 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500 }}>
              🗑️ Delete subject
            </button>
          ) : (
            <div style={{ background: 'var(--red-soft)', border: '1px solid #F5C9C4', borderRadius: 10, padding: '14px 16px' }}>
              <div style={{ fontSize: 13, color: 'var(--red)', marginBottom: 12, fontWeight: 500 }}>
                Delete "{subject.name}"? This removes all topics, PYQs and attempts permanently.
              </div>
              <div style={{ display: 'flex', gap: 8 }}>
                <button onClick={() => setConfirmDelete(false)}
                  style={{ flex: 1, padding: 9, border: '1px solid var(--border)', borderRadius: 8, background: 'white', cursor: 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13 }}>
                  Cancel
                </button>
                <button onClick={handleDelete} disabled={deleting}
                  style={{ flex: 1, padding: 9, background: 'var(--red)', color: 'white', border: 'none', borderRadius: 8, cursor: deleting ? 'not-allowed' : 'pointer', fontFamily: 'var(--font-sans)', fontSize: 13, fontWeight: 500 }}>
                  {deleting ? 'Deleting…' : 'Yes, delete'}
                </button>
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  )
}
