/**
 * Spec: specs/experiments-v3/http-agent-support.feature
 */
import { randomUUID } from "node:crypto";
import { createServer, type IncomingMessage } from "node:http";

import { freshEvaluationProject } from "../evaluations/fresh-project";
import { test as base } from "../front-door/fixtures";
import { expect, type Page } from "../test";

type Echo = {
  url: string;
  calls: string[];
  release: () => void;
};

async function inputOf(request: IncomingMessage): Promise<string> {
  let body = "";
  for await (const chunk of request) body += chunk;
  const { data } = JSON.parse(body) as { data: unknown };
  if (typeof data !== "string") throw new Error("Missing HTTP agent input");
  return data;
}

// The NLP process calls this endpoint itself. Hold the changed row until the test has
// checked its in-flight state, independent of browser or runner speed.
export const test = base.extend<{ echo: Echo }>({
  echo: async ({ page }, use) => {
    await page.route("https://cdn.jsdelivr.net/**", (route) => route.abort());
    const calls: string[] = [];
    let release!: () => void;
    const changedRow = new Promise<void>((resolve) => {
      release = resolve;
    });
    const server = createServer(async (request, response) => {
      if (request.method !== "POST" || request.url !== "/post") {
        response.writeHead(404).end();
        return;
      }
      try {
        const data = await inputOf(request);
        calls.push(data);
        if (data === "modified") await changedRow;
        response.writeHead(200, { "content-type": "application/json" });
        response.end(JSON.stringify({ json: { data } }));
      } catch {
        response.writeHead(400).end();
      }
    });
    await new Promise<void>((ready, fail) => {
      server.once("error", fail);
      server.listen(0, "127.0.0.1", ready);
    });
    try {
      const address = server.address();
      if (!address || typeof address === "string") throw new Error("Missing echo address");
      await use({ url: `http://127.0.0.1:${address.port}/post`, calls, release });
    } finally {
      release();
      server.closeAllConnections();
      await new Promise<void>((done) => server.close(() => done()));
    }
  },
});

const inputs = ["hello", "world", "test123"];
const evaluator = "Exact Match Evaluator";
const ready = { timeout: 30_000 };

export async function editCell(page: Page, row: number, column: string, value: string) {
  const cell = page.getByTestId(`cell-${row}-${column}`);
  await cell.dblclick();
  const field = page.locator("[data-floating-cell-editor]").getByRole("textbox");
  await field.fill(value);
  await field.press("Tab");
  await expect(cell).toHaveText(value);
}

export function targetCell(page: Page, row: number) {
  return page
    .locator("tr")
    .filter({ has: page.getByTestId(`cell-${row}-input`) })
    .locator("td")
    .filter({ has: page.getByRole("button", { name: evaluator, exact: true }) });
}

async function createTarget(page: Page, url: string, suffix: string) {
  await page.getByTestId("experiment-target-add").click(ready);
  await page.getByTestId("target-type-agent").click(ready);
  await page.getByTestId("new-agent-button").click(ready);
  await page.getByTestId("agent-type-http").click(ready);
  await page.getByTestId("agent-name-input").fill(`Echo ${suffix}`);
  await page.getByTestId("url-input").fill(url);
  const body = page.getByTestId("body-template-editor").locator(".monaco-editor").first();
  await expect(body).toBeVisible(ready);
  // Native paste avoids bracket completion, including on plain HTTP with no Clipboard API.
  const path = page.getByPlaceholder("$.choices[0].message.content");
  await path.fill('{"data":"{{input}}"}');
  await path.press("ControlOrMeta+a");
  await path.press("ControlOrMeta+c");
  await path.fill("$.json.data");
  await body.locator(".view-lines").first().click();
  await page.keyboard.press("ControlOrMeta+a");
  await page.keyboard.press("ControlOrMeta+v");
  await expect(body).toContainText("{{input}}");
  await page.getByTestId("save-agent-button").click();
  await expect(page.getByTestId("target-header-button")).toContainText(`Echo ${suffix}`, ready);
}

async function addEvaluator(page: Page) {
  await page.getByText("Add evaluator", { exact: true }).first().click();
  await page.getByTestId("new-evaluator-button").click(ready);
  await page.getByText("Expected Answer", { exact: true }).click(ready);
  await page.getByText(evaluator, { exact: true }).click(ready);
  await page.getByTestId("evaluator-name-input").fill(evaluator, ready);
  await page.getByTestId("save-evaluator-button").click();
  await expect(page.getByTestId("save-evaluator-button")).toBeHidden(ready);
  await expect(targetCell(page, 0)).toBeVisible(ready);
}

export async function runExperiment(page: Page, echo: Echo) {
  const slug = await freshEvaluationProject(page);
  await page.goto(`/${slug}/experiments`);
  await page.getByTestId("experiment-new-open").click(ready);
  await page.getByTestId("experiment-new-create").click(ready);
  await expect(page).toHaveURL(/experiments\/workbench\//, ready);
  await createTarget(page, echo.url, randomUUID().slice(0, 8));
  for (const [row, input] of inputs.entries()) {
    await editCell(page, row, "input", input);
    await editCell(page, row, "expected_output", input);
  }
  await addEvaluator(page);
  await page.getByTestId("run-evaluation-button").click();
  await expect(page.getByTestId("target-summary")).toContainText("100%", ready);
  await expect(page.getByTestId("run-evaluation-button")).toHaveText("Run", ready);
  expect(echo.calls.toSorted()).toEqual(inputs.toSorted());
  for (const [row, input] of inputs.entries()) {
    await expect(targetCell(page, row).getByText(input, { exact: true })).toBeVisible();
  }
}

export async function expectResult(page: Page, row: number, status: "Passed" | "Failed") {
  await targetCell(page, row).getByRole("button", { name: evaluator, exact: true }).click();
  const label = page.getByText(status, { exact: true });
  await expect(label).toBeVisible();
  await page.keyboard.press("Escape");
  await expect(label).toBeHidden();
}
