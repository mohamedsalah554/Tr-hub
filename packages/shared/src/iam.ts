import type { TechnicalRole } from "./index";

/**
 * IAM application contracts.
 * These are API/domain shapes, not direct PostgreSQL row types.
 * Never add passwords, Auth tokens, synthetic Auth emails, or service credentials here.
 */
export type MemberStatus = "active" | "inactive" | "suspended" | "archived";
export type DatabaseMemberStatus = "Active" | "Inactive" | "Suspended" | "Archived";

export type OrganizationalPositionKey =
  | "committee_chair"
  | "deputy_committee_chair"
  | "governorate_coordinator"
  | "deputy_governorate_coordinator"
  | "committee_member";

export interface OrganizationalPositionSummary {
  id: string;
  key: OrganizationalPositionKey;
  title: string;
  description: string | null;
  active: boolean;
}

export interface MemberPositionSummary {
  id: string;
  memberId: string;
  positionId: string;
  startDate: string;
  endDate: string | null;
  assignedBy: string | null;
  assignmentNote: string | null;
}

export function toDatabaseMemberStatus(status: MemberStatus): DatabaseMemberStatus {
  const values: Record<MemberStatus, DatabaseMemberStatus> = {
    active: "Active",
    inactive: "Inactive",
    suspended: "Suspended",
    archived: "Archived",
  };
  return values[status];
}

export function fromDatabaseMemberStatus(status: DatabaseMemberStatus): MemberStatus {
  const values: Record<DatabaseMemberStatus, MemberStatus> = {
    Active: "active",
    Inactive: "inactive",
    Suspended: "suspended",
    Archived: "archived",
  };
  return values[status];
}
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

export type MemberInputField =
  | "fullName"
  | "memberCode"
  | "primaryPhone"
  | "secondaryPhone"
  | "membershipReference"
  | "joinedAt";

export type MemberInputErrors = Partial<Record<MemberInputField, string>>;

/**
 * Validate user-entered member profile fields before an API request.
 * This is client/domain validation only; the trusted server must repeat it.
 */
export function validateCreateMemberInput(input: CreateMemberInput): MemberInputErrors {
  const errors: MemberInputErrors = {};
  const fullName = input.fullName.trim();

  if (fullName.length < 2) errors.fullName = "الاسم يجب ألا يقل عن حرفين.";
  else if (fullName.length > 150) errors.fullName = "الاسم أطول من الحد المسموح.";

  const optionalLimits: Array<[MemberInputField, string | null | undefined, number]> = [
    ["memberCode", input.memberCode, 32],
    ["primaryPhone", input.primaryPhone, 30],
    ["secondaryPhone", input.secondaryPhone, 30],
    ["membershipReference", input.membershipReference, 100],
  ];

  for (const [field, rawValue, maxLength] of optionalLimits) {
    const value = rawValue?.trim() ?? "";
    if (value.length > maxLength) {
      errors[field] = `القيمة أطول من الحد المسموح (${maxLength}).`;
    }
  }

  if (input.joinedAt != null && input.joinedAt !== "") {
    const value = input.joinedAt.trim();
    const parsed = /^\d{4}-\d{2}-\d{2}$/.test(value) ? new Date(`${value}T00:00:00.000Z`) : null;
    if (!parsed || Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== value) {
      errors.joinedAt = "تاريخ الانضمام يجب أن يكون تاريخًا صحيحًا بصيغة YYYY-MM-DD.";
    }
  }

  return errors;
}

/** Return a trimmed, API-ready copy only when all member fields are valid. */
export function normalizeCreateMemberInput(input: CreateMemberInput): CreateMemberInput {
  const errors = validateCreateMemberInput(input);
  if (Object.keys(errors).length > 0) {
    throw new Error("Invalid member input");
  }

  const cleanOptional = (value: string | null | undefined) => {
    const cleaned = value?.trim() ?? "";
    return cleaned.length ? cleaned : null;
  };

  return {
    fullName: input.fullName.trim(),
    memberCode: cleanOptional(input.memberCode),
    primaryPhone: cleanOptional(input.primaryPhone),
    secondaryPhone: cleanOptional(input.secondaryPhone),
    membershipReference: cleanOptional(input.membershipReference),
    joinedAt: cleanOptional(input.joinedAt),
  };
}
