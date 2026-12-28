/** Spec: specs/experiments-v3/http-agent-support.feature */
import { expect } from "../test";
import { editCell, expectResult, runExperiment, targetCell, test } from "./steps";

test.describe("Single Cell Re-execution", () => {
  test.setTimeout(150_000);

  // @scenario "Single cell re-execution for HTTP agent"
  test("re-evaluates only the changed row and refreshes the pass rate", async ({ page, echo }) => {
    await runExperiment(page, echo);
    const otherRows = () => Promise.all([0, 2].map((row) => targetCell(page, row).innerText()));
    const previous = await otherRows();
    await editCell(page, 1, "input", "modified");
    const cell = targetCell(page, 1);
    await cell.hover();
    await cell.getByTestId(/^run-cell-/).click();
    await expect.poll(() => echo.calls.slice(3), { timeout: 20_000 }).toEqual(["modified"]);
    await expect(page.getByTestId("run-evaluation-button")).toHaveText("Stop");
    await expect(cell).not.toContainText("world");
    expect(await otherRows()).toEqual(previous);
    echo.release();

    await expect(page.getByTestId("run-evaluation-button")).toHaveText("Run", { timeout: 30_000 });
    await expect(cell.getByText("modified", { exact: true })).toBeVisible();
    await expectResult(page, 1, "Failed");
    expect(await otherRows()).toEqual(previous);
    expect(echo.calls.slice(3)).toEqual(["modified"]);
    await expect(page.getByTestId("target-summary")).toContainText("67%");
  });
});
