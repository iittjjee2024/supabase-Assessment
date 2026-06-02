interface LoginStatsCardProps {
  title: string
  value: string
  icon: string
  color: string
}

export default function LoginStatsCard({ title, value, icon, color }: LoginStatsCardProps) {
  return (
    <div className={`${color} rounded-lg p-6 border border-gray-200 shadow-sm`}>
      <div className="flex items-center justify-between">
        <div>
          <p className="text-gray-600 text-sm font-medium">{title}</p>
          <p className="text-3xl font-bold text-gray-900 mt-2">{value}</p>
        </div>
        <div className="text-4xl">{icon}</div>
      </div>
    </div>
  )
}
