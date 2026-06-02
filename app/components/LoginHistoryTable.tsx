'use client'

import { formatDistanceToNow } from 'date-fns'

interface LoginRecord {
  id: number
  user_id: string
  email: string
  provider: string
  login_timestamp: string
  ip_address: string
  user_agent: string
  created_at: string
}

interface LoginHistoryTableProps {
  logins: LoginRecord[]
}

export default function LoginHistoryTable({ logins }: LoginHistoryTableProps) {
  if (logins.length === 0) {
    return (
      <div className="px-6 py-12 text-center">
        <p className="text-gray-500">No login history found</p>
      </div>
    )
  }

  return (
    <div className="overflow-x-auto">
      <table className="w-full">
        <thead className="bg-gray-50 border-b border-gray-200">
          <tr>
            <th className="px-6 py-3 text-left text-sm font-semibold text-gray-900">Date & Time</th>
            <th className="px-6 py-3 text-left text-sm font-semibold text-gray-900">Provider</th>
            <th className="px-6 py-3 text-left text-sm font-semibold text-gray-900">IP Address</th>
            <th className="px-6 py-3 text-left text-sm font-semibold text-gray-900">Device</th>
          </tr>
        </thead>
        <tbody className="divide-y divide-gray-200">
          {logins.map((login) => (
            <tr key={login.id} className="hover:bg-gray-50 transition-colors">
              <td className="px-6 py-4 text-sm text-gray-900">
                <div>
                  <p className="font-medium">
                    {new Date(login.login_timestamp).toLocaleString()}
                  </p>
                  <p className="text-gray-500 text-xs">
                    {formatDistanceToNow(new Date(login.login_timestamp), { addSuffix: true })}
                  </p>
                </div>
              </td>
              <td className="px-6 py-4 text-sm">
                <span className="px-3 py-1 bg-indigo-100 text-indigo-700 rounded-full text-xs font-medium">
                  {login.provider.charAt(0).toUpperCase() + login.provider.slice(1)}
                </span>
              </td>
              <td className="px-6 py-4 text-sm text-gray-600 font-mono">
                {login.ip_address || 'Unknown'}
              </td>
              <td className="px-6 py-4 text-sm text-gray-600">
                <div className="max-w-xs truncate text-xs" title={login.user_agent}>
                  {login.user_agent
                    ? login.user_agent.split(' ')[0]
                    : 'Unknown'}
                </div>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
