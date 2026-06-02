import { createClient } from '@/utils/supabase/server'
import { cookies } from 'next/headers'

export default async function Page() {
  const cookieStore = await cookies()
  const supabase = createClient(cookieStore)

  const { data: todos } = await supabase.from('todos').select()

  return (
    <main className="flex flex-col items-center justify-center min-h-screen bg-zinc-50 dark:bg-black p-4">
      <div className="max-w-2xl w-full bg-white dark:bg-zinc-900 rounded-lg shadow-lg p-8">
        <h1 className="text-3xl font-bold mb-6 text-black dark:text-white">Todos</h1>
        {todos && todos.length > 0 ? (
          <ul className="space-y-3">
            {todos.map((todo: any) => (
              <li
                key={todo.id}
                className="p-4 bg-zinc-100 dark:bg-zinc-800 rounded-lg text-black dark:text-white border-l-4 border-blue-500"
              >
                {todo.name}
              </li>
            ))}
          </ul>
        ) : (
          <p className="text-gray-500 dark:text-gray-400">No todos found. Create one to get started!</p>
        )}
      </div>
    </main>
  );
}
