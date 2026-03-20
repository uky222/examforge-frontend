'use client'
import { createContext, useContext, useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { auth } from '@/lib/api'

const AuthContext = createContext({})

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null)
  const [loading, setLoading] = useState(true)
  const router = useRouter()

  useEffect(() => {
  const stored = localStorage.getItem('examforge_user')
  const token = localStorage.getItem('examforge_token')
  if (stored && token) {
    try {
      const payload = JSON.parse(atob(token.split('.')[1]))
      const expired = payload.exp * 1000 < Date.now()
      if (expired) {
        localStorage.removeItem('examforge_token')
        localStorage.removeItem('examforge_user')
      } else {
        setUser(JSON.parse(stored))
      }
    } catch {
      localStorage.removeItem('examforge_token')
      localStorage.removeItem('examforge_user')
    }
  }
  setLoading(false)
}, [])

  const login = async (email, password) => {
    const data = await auth.login({ email, password })
    localStorage.setItem('examforge_token', data.token)
    localStorage.setItem('examforge_user', JSON.stringify(data.user))
    setUser(data.user)
    router.push('/dashboard')
  }

  const signup = async (email, password, full_name) => {
    await auth.signup({ email, password, full_name })
    await login(email, password)
  }

  const logout = () => {
    localStorage.removeItem('examforge_token')
    localStorage.removeItem('examforge_user')
    setUser(null)
    router.push('/login')
  }

  return (
    <AuthContext.Provider value={{ user, loading, login, signup, logout }}>
      {children}
    </AuthContext.Provider>
  )
}

export const useAuth = () => useContext(AuthContext)
