'use client'
import { useEffect } from 'react'
import { useRouter } from 'next/navigation'
import { supabase } from '@/lib/supabase'

export default function AuthCallbackPage() {
  const router = useRouter()

  useEffect(() => {
    const handleCallback = async () => {
      try {
        const { data, error } = await supabase.auth.getSession()

        if (error || !data.session) {
          console.error('Auth callback error:', error)
          router.replace('/login?error=auth_failed')
          return
        }

        const session = data.session
        const user = session.user

        // Store token and user same way as email login
        localStorage.setItem('examforge_token', session.access_token)
        localStorage.setItem('examforge_user', JSON.stringify({
          id: user.id,
          email: user.email,
          full_name: user.user_metadata?.full_name || user.user_metadata?.name || user.email.split('@')[0]
        }))

        // Create profile in DB if first time (Google login)
        try {
          await fetch(process.env.NEXT_PUBLIC_API_URL + '/api/auth/google-callback', {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ' + session.access_token
            },
            body: JSON.stringify({
              user_id: user.id,
              email: user.email,
              full_name: user.user_metadata?.full_name || user.user_metadata?.name || user.email.split('@')[0]
            })
          })
        } catch (err) {
          // Non-fatal — profile creation can fail silently
          console.error('Profile creation error:', err)
        }

        router.replace('/dashboard')
      } catch (err) {
        console.error('Callback error:', err)
        router.replace('/login?error=auth_failed')
      }
    }

    handleCallback()
  }, [])

  return (
    <div style={{ minHeight: '100vh', background: 'var(--bg)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexDirection: 'column', gap: 16 }}>
      <div style={{ width: 40, height: 40, borderRadius: '50%', border: '3px solid var(--accent)', borderTopColor: 'transparent', animation: 'spin 0.8s linear infinite' }} />
      <div style={{ fontFamily: 'var(--font-serif)', fontSize: 18, color: 'var(--text)' }}>Signing you in…</div>
      <style>{'@keyframes spin { to { transform: rotate(360deg) } }'}</style>
    </div>
  )
}
