'use client'

import { useEffect, useState } from 'react'
import { useRouter } from 'next/navigation'
import { createClient } from '@/utils/supabase/client'

export default function AuthCallback() {
  const router = useRouter()
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    const supabase = createClient()

    const handleCallback = async () => {
      try {
        const urlParams = new URLSearchParams(window.location.search)
        const code = urlParams.get('code')

        let user = null

        if (code) {
          // Exchange PKCE authorization code for a session
          const { data, error: exchangeError } = await supabase.auth.exchangeCodeForSession(code)
          if (exchangeError) {
            setError(exchangeError.message)
            setTimeout(() => router.push('/auth/login'), 2000)
            return
          }
          user = data.user
        } else {
          // No code — check for an existing session (e.g. implicit flow or re-visit)
          const { data: { user: existingUser }, error: userError } = await supabase.auth.getUser()
          if (userError || !existingUser) {
            setError('Authentication failed. Please try again.')
            setTimeout(() => router.push('/auth/login'), 2000)
            return
          }
          user = existingUser
        }

        if (!user) {
          setError('No user found after authentication.')
          setTimeout(() => router.push('/auth/login'), 2000)
          return
        }

        // Log the login event (non-blocking — don't fail the auth flow if this errors)
        try {
          const ip = await fetch('https://api.ipify.org?format=json')
            .then((res) => res.json())
            .then((data) => data.ip)
            .catch(() => 'unknown')

          await fetch('/api/auth/log-login', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              user_id: user.id,
              email: user.email,
              provider: user.app_metadata?.provider || 'google',
              ip_address: ip,
              user_agent: navigator.userAgent,
            }),
          })
        } catch (err) {
          console.error('Failed to log login:', err)
        }

        router.push('/dashboard')
      } catch (err) {
        console.error('Callback error:', err)
        setError(err instanceof Error ? err.message : 'An error occurred')
        setTimeout(() => router.push('/auth/login'), 2000)
      }
    }

    handleCallback()
  }, [router])

  if (error) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-red-50">
        <div className="text-center">
          <h1 className="text-2xl font-bold text-red-600 mb-2">Authentication Error</h1>
          <p className="text-red-600">{error}</p>
          <p className="text-gray-600 text-sm mt-2">Redirecting to login...</p>
        </div>
      </div>
    )
  }

  return (
    <div className="min-h-screen flex items-center justify-center bg-gradient-to-br from-blue-50 to-indigo-100">
      <div className="text-center">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-indigo-600 mx-auto mb-4"></div>
        <h1 className="text-2xl font-bold text-gray-900">Completing sign in...</h1>
        <p className="text-gray-600 mt-2">Please wait while we authenticate you</p>
      </div>
    </div>
  )
}
