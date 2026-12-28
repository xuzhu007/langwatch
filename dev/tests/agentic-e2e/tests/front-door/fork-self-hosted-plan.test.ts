import { requireDeploymentMode } from "../deployment-mode.ts";
import {
  ENTERPRISE_SWEEP,
  LICENCE_FAMILY,
  givenLicenceIsInstalled,
  expectEnterpriseFeaturesAvailable,
  expectNoPastedLicence,
  expectUploadRefused,
} from "../licence/licence-family.ts";
import {
  generateUniqueEmail,
  getOrgAndTeamIds,
  givenIAmOnTheMembersPage,
  thenISeeSentInviteFor,
  whenIClickAddMembers,
  whenIClickCreateInvites,
  whenICloseInviteLinkDialog,
  whenIFillEmailWith,
} from "../members/steps.ts";
import { type Page } from "../test.ts";
import { expect, test } from "./fixtures.ts";
import {
  generateFrontDoorEmail,
  givenARegisteredAccount,
  givenMyAccountHasAWorkspace,
  whenISignInWithPassword,
} from "./steps.ts";

async function expectDirectoryDenied(page: Page, organizationId: string, status: 401 | 403) {
  const input = encodeURIComponent(JSON.stringify({ organizationId }));
  for (const { feature, path } of ENTERPRISE_SWEEP) {
    const response = await page.request.get(`/api/trpc/${path}?input=${input}`);
    expect(response.status(), feature).toBe(status);
  }
}

async function createWorkspace(page: Page) {
  const email = generateFrontDoorEmail("fork-plan");
  await givenARegisteredAccount(page, { email });
  await whenISignInWithPassword(page, { email });
  await givenMyAccountHasAWorkspace(page);
  await expectNoPastedLicence({ page });
}

/** @scenario "内网自托管的目录访问受身份和组织约束" */
test("keeps the self-hosted plan separate from directory permissions", async ({ page }) => {
  requireDeploymentMode({ mode: "sh-free" });
  const other = await getOrgAndTeamIds(page);
  await page.context().clearCookies();
  await expectDirectoryDenied(page, other.organizationId, 401);

  await createWorkspace(page);
  const own = await getOrgAndTeamIds(page);
  expect(own.organizationId).not.toBe(other.organizationId);
  await expectDirectoryDenied(page, other.organizationId, 403);
  await expectEnterpriseFeaturesAvailable({ page });

  for (const licenseKey of [LICENCE_FAMILY.otherKey, LICENCE_FAMILY.raisedSeats]) {
    await expectUploadRefused({ page, licenseKey, code: "license_key_invalid" });
    await expectNoPastedLicence({ page });
    await expectEnterpriseFeaturesAvailable({ page });
    await expectDirectoryDenied(page, other.organizationId, 403);
  }
});

/** @scenario "内网组织保留原有的成员邀请策略" */
test("shows the pending invite on the self-hosted plan after storing a one-seat key", async ({
  page,
}) => {
  requireDeploymentMode({ mode: "sh-free" });
  await page.context().clearCookies();
  await createWorkspace(page);
  await givenLicenceIsInstalled({ page, licenseKey: LICENCE_FAMILY.oneSeat });
  const email = generateUniqueEmail("fork-invite");
  await givenIAmOnTheMembersPage(page);
  await whenIClickAddMembers(page);
  await whenIFillEmailWith(page, email);
  const created = page.waitForResponse((response) => response.url().includes("createInvites"));
  await whenIClickCreateInvites(page);
  expect((await created).status()).toBe(200);
  await whenICloseInviteLinkDialog(page);
  await thenISeeSentInviteFor(page, email);
});
