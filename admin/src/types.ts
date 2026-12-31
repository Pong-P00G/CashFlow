export type UserRole = 'user' | 'admin'
export type UserStatus = 'active' | 'suspended' | 'pending' | 'deleted'

export interface AdminUser {
  user_id: number
  firebase_uid: string | null
  username: string | null
  email: string | null
  role: UserRole
  status: UserStatus
  phone_number: string | null
  is_active: boolean
  is_verified: boolean
  last_login: string | null
  created_at: string | null
  updated_at: string | null
}

export interface Page<T> {
  items: T[]
  total: number
}

export interface AdminOwner {
  user_id: number
  email: string | null
  username: string | null
}

export interface StatsTotals {
  users: number
  active_users: number
  new_users: number
  verified_users: number
  logged_in_users: number
  accounts: number
  transactions: number
  budgets: number
  savings_goals: number
  currencies: number
}

export interface StatsOverview {
  range_days: number
  totals: StatsTotals
  roles: { role: string; count: number }[]
  statuses: { status: string; count: number }[]
  signups: { date: string; count: number }[]
  transactions: {
    date: string
    count: number
    income: Record<string, string>
    expense: Record<string, string>
  }[]
}

export interface UserSummary {
  user: AdminUser
  accounts: number
  transactions: number
  budgets: number
  savings_goals: number
  devices: number
  bills: number
  last_transaction_at: string | null
}

export interface Currency {
  currency_id: number
  code: string
  name: string
  symbol: string | null
  decimal_places: number
  created_at: string | null
}

export interface Account {
  account_id: number
  user_id: number
  account_name: string
  account_type: string
  currency_code: string
  opening_balance: string
  color: string | null
  icon: string | null
  is_archived: boolean
  created_at: string | null
  updated_at: string | null
  owner?: AdminOwner | null
}

export interface Transaction {
  transection_id: number
  user_id: number
  account_id: number
  category_id: number
  destination_account_id: number | null
  transection_type: string
  amount: string
  currency_code: string
  description: string | null
  payment_method: string
  merchant_name: string | null
  transaction_date: string
  status: string
  note: string | null
  created_at: string | null
  owner?: AdminOwner | null
}

export interface Budget {
  budget_id: number
  user_id: number
  category_id: number
  budget_name: string
  budget_type: string
  amount: string
  currency_code: string
  start_date: string
  end_date: string
  rollover_enabled: boolean
  created_at: string | null
  owner?: AdminOwner | null
}

export interface SavingsGoal {
  savings_goal_id: number
  user_id: number
  goal_name: string
  target_amount: string
  current_amount: string
  currency_code: string
  target_date: string
  status: string
  created_at: string | null
  owner?: AdminOwner | null
}

export interface AuditLog {
  log_id: number
  actor_user_id: number | null
  actor_email: string | null
  action: string
  entity_type: string
  entity_id: string | null
  summary: string
  changes: Record<string, unknown> | null
  ip_address: string | null
  created_at: string
}

export interface UserPayload {
  email?: string | null
  username?: string | null
  firebase_uid?: string | null
  phone_number?: string | null
  role?: UserRole
  status?: UserStatus
  is_active?: boolean
  is_verified?: boolean
}
