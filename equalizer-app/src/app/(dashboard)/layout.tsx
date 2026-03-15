import { createClient } from "@/lib/supabase/server";
import { redirect } from "next/navigation";
import { logout } from "@/app/actions/auth";

export default async function DashboardLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const supabase = await createClient();

  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");

  const { data: profile } = await supabase
    .from("profiles")
    .select("full_name, role")
    .eq("id", user.id)
    .single();

  const roleLabel = profile?.role === "program_manager" ? "מנהל תוכנית" : "מנהל מחוז";

  return (
    <div className="min-h-screen bg-gray-50">

      {/* Header */}
      <header className="bg-white border-b border-gray-100 sticky top-0 z-10">
        <div className="max-w-2xl mx-auto px-4 py-3 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className="w-8 h-8 bg-blue-600 rounded-lg flex items-center justify-center">
              <span className="text-white text-sm font-bold">ש</span>
            </div>
            <div>
              <p className="text-sm font-semibold text-gray-900 leading-none">
                {profile?.full_name ?? "שלום"}
              </p>
              <p className="text-xs text-gray-400 mt-0.5">{roleLabel}</p>
            </div>
          </div>

          <form action={logout}>
            <button
              type="submit"
              className="text-xs text-gray-400 hover:text-gray-600 transition-colors px-3 py-1.5 rounded-lg hover:bg-gray-50"
            >
              התנתקות
            </button>
          </form>
        </div>
      </header>

      {/* תוכן */}
      <main className="max-w-2xl mx-auto px-4 py-6">
        {children}
      </main>
    </div>
  );
}
