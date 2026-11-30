import { existsSync, readdirSync, readFileSync } from "node:fs";
import { resolve } from "node:path";

import { describe, expect, it } from "vitest";

import { withReplicatedRollupMigrations } from "../replicated-rollup-migrations.ts";

describe("ClickHouse migrations", () => {
  /** @scenario "Historical rollup rebuilds use the table swap supported by the database engine" */
  it("uses the upstream swap for exactly five replicated rebuilds and preserves the published SQL", async () => {
    const directory = resolve(import.meta.dirname, "../../migrations");
    const versions: string[] = [];
    const temporary = await withReplicatedRollupMigrations({
      directory,
      run: async (replicated) => {
        for (const file of readdirSync(directory).toSorted()) {
          const published = readFileSync(resolve(directory, file), "utf8");
          const candidate = readFileSync(resolve(replicated, file), "utf8");
          if (candidate === published) continue;
          versions.push(file.slice(0, 5));
          expect(published).toMatch(/^RENAME TABLE /m);
          expect(candidate).toMatch(
            /^EXCHANGE TABLES (\$\{CLICKHOUSE_DATABASE\}\.\w+) AND \1_rebuild;$/m,
          );
          expect(candidate).not.toMatch(/^RENAME TABLE |^DROP TABLE .*_old;/m);
        }
        return replicated;
      },
    });
    expect(versions).toEqual(["00058", "00064", "00065", "00066", "00069"]);
    expect(existsSync(temporary)).toBe(false);
  });

  /** @scenario Retention schema migration versions are unique */
  it("uses unique numeric migration versions", () => {
    const migrationDir = resolve(import.meta.dirname, "../../migrations");
    const versions = readdirSync(migrationDir)
      .map((file) => file.match(/^(\d+)_.*\.sql$/)?.[1])
      .filter((version): version is string => version != null);

    const duplicates = versions.filter((version, index) => versions.indexOf(version) !== index);

    expect(duplicates).toEqual([]);
  });

  /** 验证迁移兼容不支持 renameat2 的老内核。 */
  it("不在迁移中使用 EXCHANGE TABLES（renameat2 需要 Linux 3.15+ 内核）", () => {
    // EXCHANGE TABLES 依赖 renameat2(RENAME_EXCHANGE) 系统调用，在 3.10 内核
    // （如 CentOS 7）上 ClickHouse 报 Code 48 NOT_IMPLEMENTED，迁移会在启动时
    // 直接失败。用「让位 + 换入」的单条 RENAME 语句代替（参考 00058）。
    // 只扫描非注释行，允许注释里提及 EXCHANGE 以记录替代理由。
    const migrationDir = resolve(import.meta.dirname, "../../migrations");
    const offenders = readdirSync(migrationDir)
      .filter((file) => file.endsWith(".sql"))
      .flatMap((file) => {
        const lines = readFileSync(resolve(migrationDir, file), "utf8").split("\n");
        return lines
          .map((line, index) => ({ line, lineNumber: index + 1 }))
          .filter(
            ({ line }) => !line.trimStart().startsWith("--") && /\bEXCHANGE\s+TABLES\b/i.test(line),
          )
          .map(({ lineNumber }) => `${file}:${lineNumber}`);
      });

    expect(offenders).toEqual([]);
  });
  /** @scenario The pulled-cost exclusion changes the budget rollup in place */
  it("changes the budget rollup view without dropping its trigger", () => {
    // A materialised view is an insert trigger: a DROP-then-CREATE leaves a
    // gap where a debit is silently dropped, reading as headroom and letting
    // a budget authorise a request it should refuse. MODIFY QUERY swaps the
    // SELECT with the trigger never absent. Static read of the migration
    // text only — see pulledUsageLedger.integration for the live proof.
    const sql = readFileSync(
      resolve(
        import.meta.dirname,
        "../../migrations",
        ".",
        "00082_gateway_budget_scope_totals_exclude_pulled.sql",
      ),
      "utf8",
    );
    const executed = sql
      .split("\n")
      .filter((line) => !line.trimStart().startsWith("--"))
      .join("\n");

    expect(executed).toContain("MODIFY QUERY");
    expect(executed).not.toMatch(
      // DROP TABLE drops a materialised view too and leaves the same gap;
      // matching only DROP VIEW waved a reopened hole through (verified: the
      // VIEW-only pattern passed a file carrying a stray DROP TABLE of this mv).
      // Scoped to one statement so an unrelated later DROP cannot trip it.
      /DROP\s+(?:VIEW|TABLE)[^;]*gateway_budget_scope_totals_mv/i,
    );
    // The filter this migration exists to add must survive the rewrite.
    expect(executed).toContain("Scope != 'pulled'");
    // 00070's money column: a view that omits it writes an empty aggregate and
    // every calendar-window budget silently reads zero.
    expect(executed).toContain("sumState(AmountNanoUSD)");
  });
});
