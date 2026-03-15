// User roles
export type UserRole = "district_manager" | "program_manager";

// Profile - extends Supabase auth user
export interface Profile {
  id: string;
  email: string;
  full_name: string;
  role: UserRole;
  program_manager_id: string | null; // for district_managers: who is their program manager
  created_at: string;
}

// Team (קבוצה)
export interface Team {
  id: string;
  name: string;
  school_name: string | null;
  district_manager_id: string;
  notes: string | null;
  created_at: string;
  updated_at: string;
}

// Visit (ביקור)
export interface Visit {
  id: string;
  team_id: string;
  district_manager_id: string;
  visit_date: string;
  visit_type: "training" | "social_center" | "event" | "partner_meeting";
  summary: string | null;
  pre_visit_notes: string | null;
  created_at: string;
}

// Program Task (משימה שבועית ממנהל תוכנית)
export interface ProgramTask {
  id: string;
  program_manager_id: string;
  title: string;
  description: string | null;
  week_start: string; // ISO date of Monday
  created_at: string;
}

// Program Task Completion (סימון V על משימה שבועית)
export interface ProgramTaskCompletion {
  id: string;
  task_id: string;
  district_manager_id: string;
  completed: boolean;
  completed_at: string | null;
}

// Personal Task (משימה אישית של מנהל מחוז)
export interface PersonalTask {
  id: string;
  district_manager_id: string;
  title: string;
  completed: boolean;
  completed_at: string | null;
  created_at: string;
}

// Visit type labels in Hebrew
export const VISIT_TYPE_LABELS: Record<Visit["visit_type"], string> = {
  training: "אימון",
  social_center: "מרכז חברתי",
  event: "אירוע שיא",
  partner_meeting: "פגישת שותפים/בית ספר",
};
