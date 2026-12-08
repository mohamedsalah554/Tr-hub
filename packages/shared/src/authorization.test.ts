import { describe, expect, it } from "vitest";
import { hasEffectivePermission, type PermissionEvaluationInput } from "./authorization";

const activeMember: PermissionEvaluationInput = {
  lifecycle: "active",
  mustChangePassword: false,
  assignedRoles: [{ roleKey: "member", active: true, revokedAt: null }],
  rolePermissionGrants: [{
    roleKey: "member",
    permissionKey: "training.view",
    roleActive: true,
    permissionActive: true,
    revokedAt: null,
  }],
};

describe("hasEffectivePermission", () => {
  it("allows an exact permission from an active assigned role", () => {
    expect(hasEffectivePermission(activeMember, "training.view")).toBe(true);
  });

  it("does not infer one action from another", () => {
    expect(hasEffectivePermission(activeMember, "training.update")).toBe(false);
  });

  it.each(["pending", "locked", "disabled", "archived"] as const)(
    "denies every protected permission for %s accounts",
    (lifecycle) => {
      expect(hasEffectivePermission({ ...activeMember, lifecycle }, "training.view")).toBe(false);
    },
  );

  it("denies pending first-login accounts even if a role grant exists", () => {
    expect(hasEffectivePermission({ ...activeMember, mustChangePassword: true }, "training.view")).toBe(false);
  });

  it("denies revoked role assignments", () => {
    const input = {
      ...activeMember,
      assignedRoles: [{ roleKey: "member" as const, active: true, revokedAt: "2026-12-08T10:00:00Z" }],
    };
    expect(hasEffectivePermission(input, "training.view")).toBe(false);
  });

  it("denies inactive role and permission definitions", () => {
    expect(hasEffectivePermission({
      ...activeMember,
      rolePermissionGrants: [{ ...activeMember.rolePermissionGrants[0], roleActive: false }],
    }, "training.view")).toBe(false);

    expect(hasEffectivePermission({
      ...activeMember,
      rolePermissionGrants: [{ ...activeMember.rolePermissionGrants[0], permissionActive: false }],
    }, "training.view")).toBe(false);
  });

  it("denies revoked role-permission grants", () => {
    expect(hasEffectivePermission({
      ...activeMember,
      rolePermissionGrants: [{
        ...activeMember.rolePermissionGrants[0],
        revokedAt: "2026-12-08T10:00:00Z",
      }],
    }, "training.view")).toBe(false);
  });

  it("uses the union of multiple active roles without widening action keys", () => {
    const input: PermissionEvaluationInput = {
      ...activeMember,
      assignedRoles: [
        ...activeMember.assignedRoles,
        { roleKey: "deputy_admin", active: true, revokedAt: null },
      ],
      rolePermissionGrants: [
        ...activeMember.rolePermissionGrants,
        {
          roleKey: "deputy_admin",
          permissionKey: "planning.approve",
          roleActive: true,
          permissionActive: true,
          revokedAt: null,
        },
      ],
    };

    expect(hasEffectivePermission(input, "training.view")).toBe(true);
    expect(hasEffectivePermission(input, "planning.approve")).toBe(true);
    expect(hasEffectivePermission(input, "planning.update")).toBe(false);
  });

  it("fails closed for blank or unknown permission keys", () => {
    expect(hasEffectivePermission(activeMember, "")).toBe(false);
    expect(hasEffectivePermission(activeMember, "iam.accounts.manage")).toBe(false);
  });
});
