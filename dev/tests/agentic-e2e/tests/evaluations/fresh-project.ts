import {
  generateFrontDoorEmail,
  givenARegisteredAccount,
  givenMyAccountHasAWorkspace,
  whenISignInWithPassword,
} from "../front-door/steps";
import { dismissAccountOffers, firstProjectOfSession } from "../helpers";
import type { Page } from "../test";

// The workbench saves experiments immediately. A previous run would hide the empty-state
// documentation links. Keep even a developer's pinned project free of test rows and agents.
export async function freshEvaluationProject(page: Page): Promise<string> {
  await page.context().clearCookies();
  const email = generateFrontDoorEmail("experiment");
  await givenARegisteredAccount(page, { email });
  await whenISignInWithPassword(page, { email });
  await page.goto("about:blank");
  await dismissAccountOffers(page);
  await givenMyAccountHasAWorkspace(page);
  return firstProjectOfSession(page);
}
