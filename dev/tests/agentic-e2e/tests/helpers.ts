import { type Page } from "@playwright/test";

type GetAllResponse = {
  result?: {
    data?: {
      teams?: { projects?: { slug?: string }[] }[];
    }[];
  };
};

/**
 * Derives a project slug via organization.getAll, not the app-root
 * redirect — a personal-persona user lands on /coding-agents, making a URL-derived
 * slug non-deterministic. `E2E_PROJECT_SLUG` pins one for local runs.
 */
export async function getProjectSlug(page: Page): Promise<string> {
  const pinned = process.env.E2E_PROJECT_SLUG;
  if (pinned) return pinned;
  return firstProjectOfSession(page);
}

export async function firstProjectOfSession(page: Page): Promise<string> {
  const response = await page.request.get(
    "/api/trpc/organization.getAll?input=" + encodeURIComponent(JSON.stringify({})),
  );
  const data = (await response.json().catch(() => null)) as GetAllResponse | null;
  const orgs = data?.result?.data ?? [];
  for (const org of orgs) {
    for (const team of org.teams ?? []) {
      const slug = (team.projects ?? [])[0]?.slug;
      if (slug) {
        return slug;
      }
    }
  }
  throw new Error(
    `Could not derive a project slug from organization.getAll (status ${response.status()})`,
  );
}

// A fresh account can be offered both a passkey and a team to join. Either modal covers the page.
export async function dismissAccountOffers(page: Page): Promise<void> {
  for (const action of ["user.dismissSecureAccountNudge", "identity.joinRequests.dismissOffer"]) {
    const response = await page.request.post(`/api/trpc/${action}`, { data: {} });
    const result = await response.json();
    if (!response.ok() || result?.error) {
      throw new Error(
        `${action} failed: ${response.status()} ${JSON.stringify(result).slice(0, 500)}`,
      );
    }
  }
}
