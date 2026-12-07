/** Shared domain primitives. Keep these independent from database row shapes. */

export type AccountLifecycle =
  | "pending"
  | "active"
  | "locked"
  | "disabled"
  | "archived";

export type TechnicalRole =
  | "super_admin"
  | "system_admin"
  | "deputy_admin"
  | "member";

export interface AuthenticatedUser {
  /** Stable internal application account identifier. */
  accountId: string;
  /** Stable member identifier, when linked. */
  memberId: string | null;
  lifecycle: AccountLifecycle;
  roles: TechnicalRole[];
  mustChangePassword: boolean;
}

export interface PageResult<T> {
  items: T[];
  nextCursor: string | null;
}

export type ApiErrorCode =
  | "UNAUTHENTICATED"
  | "FORBIDDEN"
  | "NOT_FOUND"
  | "VALIDATION_ERROR"
  | "RATE_LIMITED"
  | "CONFLICT"
  | "INTERNAL_ERROR";

export * from "./iam";
