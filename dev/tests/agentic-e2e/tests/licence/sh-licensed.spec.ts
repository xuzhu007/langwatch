import { requireDeploymentMode } from "../deployment-mode.ts";
import {
  generateUniqueEmail,
  getOrgAndTeamIds,
  givenIAmOnTheMembersPage,
  thenISeeSentInviteFor,
  thenISeeSuccessToast,
  whenIClickAddMembers,
  whenIClickCreateInvites,
  whenICloseInviteLinkDialog,
  whenIFillEmailWith,
} from "../members/steps";
import { expect, test } from "../test.ts";
import {
  LICENCE_FAMILY,
  givenLicenceIsInstalled,
  removePastedLicence,
  expectEnterpriseFeaturesAvailable,
  expectNoPastedLicence,
  expectUploadRefused,
} from "./licence-family.ts";

/** Feature: Licence journeys on a self-hosted stack (specs/e2e/licence-journeys.feature). */
test.describe("Licence journeys on sh-licensed", () => {
  test.beforeEach(async ({ page }) => {
    requireDeploymentMode({ mode: "sh-licensed" });
    await removePastedLicence({ page });
    await expectNoPastedLicence({ page });
  });
  test.afterEach(async ({ page }) => {
    await removePastedLicence({ page });
    await expectNoPastedLicence({ page });
  });

  /** @scenario "A configured licence entitles the organization before anything is pasted" */
  test("a configured licence entitles the organization", async ({ page }) => {
    await expectEnterpriseFeaturesAvailable({ page });
  });

  /** @scenario "An administrator pastes a valid licence key on the licence page" */
  test("an administrator pastes a valid licence key", async ({ page }) => {
    await page.goto("/settings/license");
    await page.getByTestId("license-replace").click();
    await page.getByText("License key", { exact: true }).click();
    await page.getByTestId("license-key-input").fill(LICENCE_FAMILY.enterprise);
    await page.getByTestId("license-replace-submit").click();
    // Only a stored key can be removed. The instance licence already showed "Valid".
    await expect(page.getByTestId("license-remove")).toBeVisible();
    await expect(page.getByText("Valid", { exact: true })).toBeVisible();
    await expect(page.getByTestId("license-plan")).toContainText("Enterprise");
  });

  /** @scenario "A licence with one payload byte changed is refused" */
  test("a tampered licence is refused", async ({ page }) => {
    await expectUploadRefused({
      page,
      licenseKey: LICENCE_FAMILY.tamperedByte,
      code: "license_key_invalid",
    });
    await expectNoPastedLicence({ page });
  });

  /** @scenario "A licence signed by a key the stack does not trust is refused" */
  test("a licence signed by another key is refused", async ({ page }) => {
    await expectUploadRefused({
      page,
      licenseKey: LICENCE_FAMILY.otherKey,
      code: "license_key_invalid",
    });
    await expectNoPastedLicence({ page });
  });

  /** @scenario "A licence whose plan was swapped after signing is refused" */
  test("a licence with a swapped plan is refused", async ({ page }) => {
    await expectUploadRefused({
      page,
      licenseKey: LICENCE_FAMILY.swappedPlan,
      code: "license_key_invalid",
    });
  });

  /** @scenario "Text that is not a licence is refused" */
  test("text that is not a licence is refused", async ({ page }) => {
    await expectUploadRefused({
      page,
      licenseKey: LICENCE_FAMILY.notALicence,
      code: "license_key_invalid",
    });
  });

  /** @scenario "An expired licence is refused on upload" */
  test("an expired licence is refused", async ({ page }) => {
    await expectUploadRefused({
      page,
      licenseKey: LICENCE_FAMILY.expired,
      code: "license_expired",
    });
    await expectNoPastedLicence({ page });
  });

  /** @scenario "An invite beyond a one-seat licence is refused, and the same invite succeeds with seats" */
  test("an invite beyond a one-seat licence is refused", async ({ page }) => {
    const email = generateUniqueEmail("licence-seat");
    await givenLicenceIsInstalled({ page, licenseKey: LICENCE_FAMILY.oneSeat });
    await givenIAmOnTheMembersPage(page);
    await whenIClickAddMembers(page);
    await whenIFillEmailWith(page, email);
    await whenIClickCreateInvites(page);
    await expect(
      page.getByRole("heading", { name: "No seats left on your license" }),
    ).toBeVisible();

    // The drawer refuses locally. Check the server guard independently of the UI.
    const { organizationId, teamId } = await getOrgAndTeamIds(page);
    const refused = await page.request.post("/api/trpc/invite.createInvites", {
      data: {
        organizationId,
        invites: [{ email, role: "MEMBER", teams: [{ teamId, role: "MEMBER" }] }],
      },
    });
    expect(refused.status()).toBe(403);
    expect(await refused.text()).toContain("member_seat_limit_reached");
    const input = encodeURIComponent(JSON.stringify({ organizationId }));
    const pending = await page.request.get(
      `/api/trpc/invite.getOrganizationPendingInvites?input=${input}`,
    );
    expect(pending.status()).toBe(200);
    const invites = (await pending.json()).result.data;
    expect(invites).not.toContainEqual(expect.objectContaining({ email }));

    await givenLicenceIsInstalled({ page, licenseKey: LICENCE_FAMILY.enterprise });
    await givenIAmOnTheMembersPage(page);
    await whenIClickAddMembers(page);
    await whenIFillEmailWith(page, email);
    await whenIClickCreateInvites(page);
    await thenISeeSuccessToast(page, "Invite created successfully");
    await whenICloseInviteLinkDialog(page);
    await thenISeeSentInviteFor(page, email);
  });
});
