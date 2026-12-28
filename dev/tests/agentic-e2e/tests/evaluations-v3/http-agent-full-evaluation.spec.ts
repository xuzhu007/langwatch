/**
 * Spec: specs/experiments-v3/http-agent-support.feature
 * Spec: specs/self-hosting/outbound/offline-defaults.feature
 */
import { expect } from "../test";
import { expectResult, runExperiment, test } from "./steps";

test.describe("Full Evaluation Run with HTTP Agent Target", () => {
  test.setTimeout(150_000);

  // @scenario "Full evaluation run with HTTP agent target"
  // @scenario "The HTTP agent editor works without a public CDN"
  test("complete HTTP agent evaluation workflow", async ({ page, echo }) => {
    const assets: URL[] = [];
    page.on("request", (request) => {
      const url = new URL(request.url());
      if (url.pathname.endsWith("/vs/loader.js")) assets.push(url);
    });
    await runExperiment(page, echo);
    expect(assets.map((url) => url.origin)).toEqual([new URL(page.url()).origin]);
    for (const row of [0, 1, 2]) await expectResult(page, row, "Passed");
  });
});
