'use client'
import Link from 'next/link'
import { usePathname } from 'next/navigation'
import { useAuth } from '@/context/AuthContext'

const nav = [
  {
    section: 'Main', items: [
      { href: '/dashboard', label: 'Dashboard' },
      { href: '/papers', label: 'Model Papers' },
      { href: '/notes', label: 'Notes & Insights' },
      { href: '/pyq-tracker', label: 'PYQ Tracker' }
    ]
  },
  {
    section: 'Track', items: [
      { href: '/progress', label: 'Progress' }
    ]
  }
]

export default function Sidebar() {
  const pathname = usePathname()
  const { user, logout } = useAuth()
  const initials = user?.full_name?.split(' ').map(n => n[0]).join('').toUpperCase().slice(0, 2) || 'EF'

  return (
    <aside style={{ width: 'var(--sidebar-w)', minHeight: '100vh', background: 'var(--surface)', borderRight: '1px solid var(--border)', display: 'flex', flexDirection: 'column', padding: '24px 0', position: 'fixed', top: 0, left: 0, zIndex: 100 }}>

      <div style={{ padding: '0 20px 24px', borderBottom: '1px solid var(--border)', marginBottom: 16 }}>
        <Link href="/dashboard" style={{ textDecoration: 'none' }}>
          <div style={{ fontFamily: 'var(--font-serif)', fontSize: 20, fontWeight: 500, letterSpacing: '-0.3px' }}>
            Exam<span style={{ color: 'var(--accent)' }}>Forge</span>
          </div>
        </Link>
      </div>

      {nav.map(section => (
        <div key={section.section} style={{ padding: '0 12px', marginBottom: 8 }}>
          <div style={{ fontSize: 10, fontWeight: 500, letterSpacing: '0.08em', textTransform: 'uppercase', color: 'var(--text-3)', padding: '0 8px', marginBottom: 4 }}>
            {section.section}
          </div>
          {section.items.map(item => {
            const active = pathname === item.href || pathname.startsWith(item.href + '/')
            return (
              <Link key={item.label} href={item.href} style={{ display: 'flex', alignItems: 'center', gap: 9, padding: 8, borderRadius: 7, textDecoration: 'none', fontSize: 13.5, fontWeight: active ? 500 : 400, color: active ? 'var(--accent)' : 'var(--text-2)', background: active ? 'var(--accent-soft)' : 'transparent', marginBottom: 2 }}>
                {item.label}
              </Link>
            )
          })}
        </div>
      ))}

      <div style={{ marginTop: 'auto', padding: '16px 12px 0', borderTop: '1px solid var(--border)' }}>
        <div onClick={logout} style={{ display: 'flex', alignItems: 'center', gap: 10, padding: 8, borderRadius: 7, cursor: 'pointer' }}>
          <div style={{ width: 28, height: 28, borderRadius: '50%', background: 'var(--accent)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 11, fontWeight: 500, color: 'white' }}>
            {initials}
          </div>
          <div>
            <div style={{ fontSize: 13, fontWeight: 500, color: 'var(--text)' }}>{user?.full_name || 'Student'}</div>
            <div style={{ fontSize: 11, color: 'var(--text-3)' }}>Click to logout</div>
          </div>
        </div>
      </div>

    </aside>
  )
}