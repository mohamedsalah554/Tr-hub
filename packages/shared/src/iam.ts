import type { TechnicalRole } from "./index";

/**
 * IAM application contracts.
 * These are API/domain shapes, not direct PostgreSQL row types.
 * Never add passwords, Auth tokens, synthetic Auth emails, or service credentials here.
 */
export type MemberStatus = "active" | "inactive" | "suspended" | "archived";
export type AccountStatus = "pending" | "active" | "locked" | "disabled" | "archived";
export type AuthProvider = "pending" | "supabase" | "custom";

export interface MemberSummary {
  id: string;
  memberCode: string | null;
  fullName: string;
  primaryPhone: string | null;
  secondaryPhone: string | null;
  membershipReference: string | null;
  joinedAt: string | null;
  status: MemberStatus;
}

export interface AccountSummary {
  id: string;
  memberId: string;
  username: string;
  displayName: string;
  provider: AuthProvider;
  status: AccountStatus;
  mustChangePassword: boolean;
  lastLoginAt: string | null;
}

export interface RoleSummary { id: string; key: TechnicalRole; name: string; active: boolean; }
export interface PermissionSummary { key: string; module: string; sensitive: boolean; }

export interface AccountProvisioningResult {
  account: AccountSummary;
  /** Returned once by the trusted server only; never persisted in application state. */
  temporaryPassword: string;
}

export interface CreateMemberInput {
  fullName: string;
  memberCode?: string | null;
  primaryPhone?: string | null;
  secondaryPhone?: string | null;
  membershipReference?: string | null;
  joinedAt?: string | null;
}

export interface CreateAccountInput { memberId: string; username: string; displayName: string; }

const USERNAME_PATTERN = /^[a-zA-Z0-9._-]{3,64}$/;

/** Normalize usernames consistently before lookup and uniqueness checks. */
export function normalizeUsername(value: string): string {
  return value.trim().toLocaleLowerCase("en-US");
}

export function isValidUsername(value: string): boolean {
  return USERNAME_PATTERN.test(value.trim());
}

export function isAccountAllowedToAuthenticate(status: AccountStatus): boolean {
  return status === "active" || status === "pending";
}

export function canEnterApplication(account: Pick<AccountSummary, "status" | "mustChangePassword">): boolean {
  return account.status === "active" && !account.mustChangePassword;
}