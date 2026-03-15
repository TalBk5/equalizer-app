-- ============================================================
-- הוספת משתמשים ראשוניים לרשימת המורשים
-- הרץ את זה ב-SQL Editor של Supabase
-- ============================================================

-- מנהל תוכנית ראשון (טל)
INSERT INTO public.authorized_users (email, role, full_name)
VALUES ('tal@the-equalizer.org', 'program_manager', 'טל')
ON CONFLICT (email) DO NOTHING;

-- ============================================================
-- אחרי שתרשם עם המייל הזה ב-Supabase Auth,
-- ה-trigger יצור פרופיל אוטומטית.
--
-- כדי להירשם: בדפדפן, לך ל-/login ולחץ "כניסה"
-- אם מופיעה שגיאה "Invalid login credentials" - עדיין לא נרשמת.
-- הרשמה ראשונית: הרץ את ה-SQL הבא ב-Supabase Auth:
-- ============================================================

-- לא צריך SQL להרשמה - Supabase Auth עושה זאת דרך הממשק
-- ב-Supabase Dashboard: Authentication → Users → Add User
-- הכנס: tal@the-equalizer.org + סיסמה לבחירתך
-- ============================================================
