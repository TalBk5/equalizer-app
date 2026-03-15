-- ============================================================
-- equalizer-app | Database Schema
-- מלווה מנהל מחוז - עמותת שער שוויון
-- ============================================================

-- הפעל RLS (Row Level Security) על כל הטבלאות
-- זה מבטיח שכל משתמש רואה רק את הנתונים שלו

-- ============================================================
-- 1. PROFILES - פרופיל משתמש (מרחיב את auth.users של Supabase)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  email TEXT NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('district_manager', 'program_manager')),
  program_manager_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  -- מנהל מחוז משויך למנהל תוכנית אחד
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- כל משתמש יכול לקרוא רק את הפרופיל שלו
CREATE POLICY "users can view own profile"
  ON public.profiles FOR SELECT
  USING (auth.uid() = id);

-- מנהל תוכנית יכול לקרוא פרופילים של המנהלים שלו
CREATE POLICY "program managers can view their district managers"
  ON public.profiles FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = 'program_manager'
        AND profiles.program_manager_id = auth.uid()
    )
  );

-- עדכון פרופיל עצמי בלבד
CREATE POLICY "users can update own profile"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id);

-- ============================================================
-- 2. AUTHORIZED_USERS - whitelist של מיילים מאושרים
-- ============================================================
CREATE TABLE IF NOT EXISTS public.authorized_users (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('district_manager', 'program_manager')),
  program_manager_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  full_name TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.authorized_users ENABLE ROW LEVEL SECURITY;

-- רק משתמשים מחוברים יכולים לבדוק את הרשימה (לצורך validation בלבד)
CREATE POLICY "authenticated users can check whitelist"
  ON public.authorized_users FOR SELECT
  TO authenticated
  USING (true);

-- ============================================================
-- 3. TEAMS - קבוצות (כל מנהל מחוז מכניס את הקבוצות שלו)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.teams (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  school_name TEXT,
  district_manager_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
  updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.teams ENABLE ROW LEVEL SECURITY;

-- מנהל מחוז רואה רק את הקבוצות שלו
CREATE POLICY "district managers can manage own teams"
  ON public.teams FOR ALL
  USING (auth.uid() = district_manager_id);

-- מנהל תוכנית רואה קבוצות של המנהלים שלו
CREATE POLICY "program managers can view their teams"
  ON public.teams FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = 'program_manager'
        AND teams.district_manager_id IN (
          SELECT id FROM public.profiles
          WHERE program_manager_id = auth.uid()
        )
    )
  );

-- עדכון אוטומטי של updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER teams_updated_at
  BEFORE UPDATE ON public.teams
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ============================================================
-- 4. VISITS - ביקורי שטח
-- ============================================================
CREATE TABLE IF NOT EXISTS public.visits (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  team_id UUID REFERENCES public.teams(id) ON DELETE CASCADE NOT NULL,
  district_manager_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  visit_date DATE NOT NULL,
  visit_type TEXT NOT NULL CHECK (visit_type IN ('training', 'social_center', 'event', 'partner_meeting')),
  summary TEXT,
  pre_visit_notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.visits ENABLE ROW LEVEL SECURITY;

-- מנהל מחוז מנהל רק את הביקורים שלו
CREATE POLICY "district managers can manage own visits"
  ON public.visits FOR ALL
  USING (auth.uid() = district_manager_id);

-- מנהל תוכנית רואה ביקורים של המנהלים שלו
CREATE POLICY "program managers can view their visits"
  ON public.visits FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = 'program_manager'
        AND visits.district_manager_id IN (
          SELECT id FROM public.profiles
          WHERE program_manager_id = auth.uid()
        )
    )
  );

-- ============================================================
-- 5. PROGRAM_TASKS - משימות שבועיות של מנהל תוכנית
-- ============================================================
CREATE TABLE IF NOT EXISTS public.program_tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  program_manager_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  description TEXT,
  week_start DATE NOT NULL, -- תאריך יום שני של השבוע
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.program_tasks ENABLE ROW LEVEL SECURITY;

-- מנהל תוכנית מנהל את המשימות שלו
CREATE POLICY "program managers can manage own tasks"
  ON public.program_tasks FOR ALL
  USING (auth.uid() = program_manager_id);

-- מנהלי מחוז רואים משימות של המנהל שלהם
CREATE POLICY "district managers can view their program tasks"
  ON public.program_tasks FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.program_manager_id = program_tasks.program_manager_id
    )
  );

-- ============================================================
-- 6. PROGRAM_TASK_COMPLETIONS - סימון V על משימות שבועיות
-- ============================================================
CREATE TABLE IF NOT EXISTS public.program_task_completions (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  task_id UUID REFERENCES public.program_tasks(id) ON DELETE CASCADE NOT NULL,
  district_manager_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  completed BOOLEAN DEFAULT FALSE NOT NULL,
  completed_at TIMESTAMPTZ,
  UNIQUE(task_id, district_manager_id) -- כל מנהל יכול לסמן כל משימה פעם אחת
);

ALTER TABLE public.program_task_completions ENABLE ROW LEVEL SECURITY;

-- מנהל מחוז מנהל את הסימונים שלו
CREATE POLICY "district managers can manage own completions"
  ON public.program_task_completions FOR ALL
  USING (auth.uid() = district_manager_id);

-- מנהל תוכנית רואה סימוני המנהלים שלו
CREATE POLICY "program managers can view completions"
  ON public.program_task_completions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid()
        AND p.role = 'program_manager'
        AND program_task_completions.district_manager_id IN (
          SELECT id FROM public.profiles
          WHERE program_manager_id = auth.uid()
        )
    )
  );

-- ============================================================
-- 7. PERSONAL_TASKS - משימות אישיות של מנהל מחוז
-- ============================================================
CREATE TABLE IF NOT EXISTS public.personal_tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  district_manager_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  completed BOOLEAN DEFAULT FALSE NOT NULL,
  completed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.personal_tasks ENABLE ROW LEVEL SECURITY;

-- מנהל מחוז מנהל רק את המשימות שלו
CREATE POLICY "district managers can manage own personal tasks"
  ON public.personal_tasks FOR ALL
  USING (auth.uid() = district_manager_id);

-- ============================================================
-- 8. פונקציה אוטומטית: יצירת פרופיל אחרי הרשמה
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  auth_record public.authorized_users%ROWTYPE;
BEGIN
  -- בדוק אם המייל מאושר
  SELECT * INTO auth_record
  FROM public.authorized_users
  WHERE email = NEW.email;

  IF FOUND THEN
    INSERT INTO public.profiles (id, email, full_name, role, program_manager_id)
    VALUES (
      NEW.id,
      NEW.email,
      auth_record.full_name,
      auth_record.role,
      auth_record.program_manager_id
    );
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
