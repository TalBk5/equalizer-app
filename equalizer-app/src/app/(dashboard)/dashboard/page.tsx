import { createClient } from "@/lib/supabase/server";

export default async function DashboardPage() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();

  const { data: profile } = await supabase
    .from("profiles")
    .select("full_name, role")
    .eq("id", user!.id)
    .single();

  const isManager = profile?.role === "program_manager";

  return (
    <div className="space-y-6">
      {/* ברכה */}
      <div>
        <h1 className="text-xl font-bold text-gray-900">
          שלום, {profile?.full_name?.split(" ")[0]} 👋
        </h1>
        <p className="text-sm text-gray-500 mt-1">
          {isManager ? "מנהל תוכנית | שער שוויון" : "מנהל מחוז | שער שוויון"}
        </p>
      </div>

      {/* כרטיסי ניווט - יתמלאו בשלבים הבאים */}
      <div className="grid grid-cols-2 gap-3">
        <NavCard
          icon="👥"
          title="הקבוצות שלי"
          description="ניהול קבוצות והערות"
          href="/teams"
          color="blue"
        />
        <NavCard
          icon="📍"
          title="ביקורים"
          description="תכנון ותיעוד"
          href="/visits"
          color="green"
        />
        <NavCard
          icon="✅"
          title="משימות"
          description="שבועיות ואישיות"
          href="/tasks"
          color="purple"
        />
        {isManager && (
          <NavCard
            icon="📊"
            title="סקירת מחוזות"
            description="מבט על"
            href="/overview"
            color="orange"
          />
        )}
      </div>

      {/* באנר זמני */}
      <div className="bg-blue-50 border border-blue-100 rounded-2xl p-4 text-center">
        <p className="text-blue-700 text-sm font-medium">
          ✓ התחברת בהצלחה!
        </p>
        <p className="text-blue-500 text-xs mt-1">
          השלבים הבאים: קבוצות, ביקורים ומשימות
        </p>
      </div>
    </div>
  );
}

function NavCard({
  icon,
  title,
  description,
  href,
  color,
}: {
  icon: string;
  title: string;
  description: string;
  href: string;
  color: "blue" | "green" | "purple" | "orange";
}) {
  const colors = {
    blue: "bg-blue-50 border-blue-100",
    green: "bg-green-50 border-green-100",
    purple: "bg-purple-50 border-purple-100",
    orange: "bg-orange-50 border-orange-100",
  };

  return (
    <a
      href={href}
      className={`${colors[color]} border rounded-2xl p-4 block hover:opacity-80 transition-opacity`}
    >
      <span className="text-2xl">{icon}</span>
      <p className="font-semibold text-gray-800 text-sm mt-2">{title}</p>
      <p className="text-gray-500 text-xs mt-0.5">{description}</p>
    </a>
  );
}
