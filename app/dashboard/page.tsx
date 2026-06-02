import { createClient } from '@/utils/supabase/server'
import { cookies } from 'next/headers'
import { redirect } from 'next/navigation'
import LogoutButton from '@/components/LogoutButton'
import LoginStatsCard from '@/components/LoginStatsCard'
import LoginHistoryTable from '@/components/LoginHistoryTable'

export default async function Dashboard() {
  const cookieStore = await cookies()
  const supabase = createClient(cookieStore)
  const {
    data: { user },
    error: userError,
  } = await supabase.auth.getUser()

  if (userError || !user) {
    redirect('/auth/login')
  }
  const { data: statsData, error: statsError } = await supabase.rpc('get_login_statistics', {
    p_user_id: user.id,
  })
  const { data: historyData, error: historyError } = await supabase.rpc('get_login_history', {
    p_user_id: user.id,
    p_limit: 50,
    p_offset: 0,
  })

  const stats = statsData?.[0] || {
    total_logins: 0,
    unique_providers: [],
    last_login: null,
    logins_today: 0,
    logins_this_week: 0,
    logins_this_month: 0,
  }

  const logins = historyData || []

  return (
    <div className="min-h-screen bg-gradient-to-br from-gray-50 to-gray-100">
      <header className="bg-white shadow-sm border-b border-gray-200">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-4 flex justify-between items-center">
          <div>
            <h1 className="text-3xl font-bold text-gray-900">Dashboard</h1>
            <p className="text-gray-600 mt-1">Welcome, {user.email}</p>
          </div>
          <LogoutButton />
        </div>
      </header>
      <main className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* Stats Grid */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4 mb-8">
          <LoginStatsCard
            title="Total Logins"
            value={stats.total_logins.toString()}
            icon="🔐"
            color="bg-blue-50"
          />
          <LoginStatsCard
            title="Logins Today"
            value={stats.logins_today.toString()}
            icon="📅"
            color="bg-green-50"
          />
          <LoginStatsCard
            title="This Week"
            value={stats.logins_this_week.toString()}
            icon="📊"
            color="bg-purple-50"
          />
          <LoginStatsCard
            title="This Month"
            value={stats.logins_this_month.toString()}
            icon="📈"
            color="bg-orange-50"
          />
        </div>
        {stats.unique_providers && stats.unique_providers.length > 0 && (
          <div className="mb-8 p-6 bg-white rounded-lg shadow-sm border border-gray-200">
            <h2 className="text-lg font-semibold text-gray-900 mb-3">Login Methods</h2>
            <div className="flex flex-wrap gap-2">
              {stats.unique_providers.map((provider: string) => (
                <span
                  key={provider}
                  className="px-4 py-2 bg-indigo-100 text-indigo-700 rounded-full text-sm font-medium"
                >
                  {provider.charAt(0).toUpperCase() + provider.slice(1)}
                </span>
              ))}
            </div>
          </div>
        )}
        <div className="bg-white rounded-lg shadow-sm border border-gray-200">
          <div className="px-6 py-4 border-b border-gray-200">
            <h2 className="text-lg font-semibold text-gray-900">Recent Login Activity</h2>
            <p className="text-sm text-gray-600 mt-1">Last 50 login attempts</p>
          </div>
          <LoginHistoryTable logins={logins} />
        </div>
      </main>
    </div>
  )
}
