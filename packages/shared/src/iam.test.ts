import { describe, expect, it } from "vitest";
import {
  canEnterApplication,
  isAccountAllowedToAuthenticate,
  isValidUsername,
  normalizeUsername,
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
