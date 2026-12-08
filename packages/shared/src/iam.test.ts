import { describe, expect, it } from "vitest";
import {
  canEnterApplication,
  isAccountAllowedToAuthenticate,
  isValidUsername,
  normalizeUsername,
  fromDatabaseMemberStatus,
  toDatabaseMemberStatus,
} from "./iam";

describe("username rules", () => {
  it("normalizes whitespace and case consistently", () => {
    expect(normalizeUsername("  MoHaMeD.Salah  ")).toBe("mohamed.salah");
  });

  it("accepts the documented username character set and length", () => {
    expect(isValidUsername("mohamed.salah_01")).toBe(true);
    expect(isValidUsername("ab")).toBe(false);
    expect(isValidUsername("name with spaces")).toBe(false);
    expect(isValidUsername("name@domain")).toBe(false);
  });
});

describe("account lifecycle gates", () => {
  it("allows active and pending identities to attempt authentication", () => {
    expect(isAccountAllowedToAuthenticate("active")).toBe(true);
    expect(isAccountAllowedToAuthenticate("pending")).toBe(true);
  });

  it("blocks locked, disabled, and archived identities", () => {
    expect(isAccountAllowedToAuthenticate("locked")).toBe(false);
    expect(isAccountAllowedToAuthenticate("disabled")).toBe(false);
    expect(isAccountAllowedToAuthenticate("archived")).toBe(false);
  });

  it("requires active status and completed first-login password change for app access", () => {
    expect(canEnterApplication({ status: "active", mustChangePassword: false })).toBe(true);
    expect(canEnterApplication({ status: "active", mustChangePassword: true })).toBe(false);
    expect(canEnterApplication({ status: "pending", mustChangePassword: true })).toBe(false);
    expect(canEnterApplication({ status: "locked", mustChangePassword: false })).toBe(false);
  });
});


describe("member profile validation", () => {
  it("accepts a valid profile with optional fields omitted", async () => {
    const { validateCreateMemberInput } = await import("./iam");
    expect(validateCreateMemberInput({ fullName: "محمد صلاح" })).toEqual({});
  });

  it("rejects blank or too-short names", async () => {
    const { validateCreateMemberInput } = await import("./iam");
    expect(validateCreateMemberInput({ fullName: " " }).fullName).toBeTruthy();
    expect(validateCreateMemberInput({ fullName: "م" }).fullName).toBeTruthy();
  });

  it("enforces documented maximum lengths for optional fields", async () => {
    const { validateCreateMemberInput } = await import("./iam");
    const errors = validateCreateMemberInput({
      fullName: "اسم تجريبي",
      memberCode: "x".repeat(33),
      primaryPhone: "1".repeat(31),
      membershipReference: "r".repeat(101),
    });
    expect(errors.memberCode).toBeTruthy();
    expect(errors.primaryPhone).toBeTruthy();
    expect(errors.membershipReference).toBeTruthy();
  });

  it("accepts valid ISO calendar dates and rejects impossible dates", async () => {
    const { validateCreateMemberInput } = await import("./iam");
    expect(validateCreateMemberInput({ fullName: "اسم تجريبي", joinedAt: "2026-12-08" }).joinedAt).toBeUndefined();
    expect(validateCreateMemberInput({ fullName: "اسم تجريبي", joinedAt: "2026-02-30" }).joinedAt).toBeTruthy();
    expect(validateCreateMemberInput({ fullName: "اسم تجريبي", joinedAt: "08/12/2026" }).joinedAt).toBeTruthy();
  });

  it("trims profile fields and converts empty optional values to null", async () => {
    const { normalizeCreateMemberInput } = await import("./iam");
    expect(normalizeCreateMemberInput({
      fullName: "  محمد صلاح  ",
      memberCode: "  TR-010  ",
      primaryPhone: "  ",
    })).toEqual({
      fullName: "محمد صلاح",
      memberCode: "TR-010",
      primaryPhone: null,
      secondaryPhone: null,
      membershipReference: null,
      joinedAt: null,
    });
  });

  it("does not normalize invalid input silently", async () => {
    const { normalizeCreateMemberInput } = await import("./iam");
    expect(() => normalizeCreateMemberInput({ fullName: "" })).toThrow("Invalid member input");
  });
});


describe("member status database mapping", () => {
  it("maps every application status to the exact database value", () => {
    expect(toDatabaseMemberStatus("active")).toBe("Active");
    expect(toDatabaseMemberStatus("inactive")).toBe("Inactive");
    expect(toDatabaseMemberStatus("suspended")).toBe("Suspended");
    expect(toDatabaseMemberStatus("archived")).toBe("Archived");
  });

  it("maps every database status to the application value", () => {
    expect(fromDatabaseMemberStatus("Active")).toBe("active");
    expect(fromDatabaseMemberStatus("Inactive")).toBe("inactive");
    expect(fromDatabaseMemberStatus("Suspended")).toBe("suspended");
    expect(fromDatabaseMemberStatus("Archived")).toBe("archived");
  });
});
