import { cp, mkdtemp, readFile, readdir, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";

const REBUILT_TABLES = new Map([
  ["00058_gateway_budget_scope_totals_utc.sql", "gateway_budget_scope_totals"],
  ["00064_replicate_gateway_budget_scope_totals.sql", "gateway_budget_scope_totals"],
  ["00065_replicate_trace_analytics_rollup.sql", "trace_analytics_rollup"],
  ["00066_replicate_evaluation_analytics_rollup.sql", "evaluation_analytics_rollup"],
  ["00069_gateway_budget_scope_totals_budget_grain.sql", "gateway_budget_scope_totals"],
]);

/** Restore the upstream EXCHANGE on Replicated databases, which reject a multi-table RENAME. */
export function replicatedRollupSql({ file, sql }: { file: string; sql: string }): string {
  const table = REBUILT_TABLES.get(file);
  if (!table) return sql;
  const live = `\${CLICKHOUSE_DATABASE}.${table}`;
  const cleanup = `DROP TABLE IF EXISTS ${live}_old;`;
  const blockBoundary = "\n-- +goose StatementEnd\n\n-- +goose StatementBegin\n";
  const rename = `RENAME TABLE ${live} TO ${live}_old,\n             ${live}_rebuild TO ${live};`;
  const legacySwap = [cleanup, rename, cleanup].join(blockBoundary);
  // A caller can supply a different migration directory with its own SQL under the same name.
  return sql.replace(legacySwap, `EXCHANGE TABLES ${live} AND ${live}_rebuild;`);
}

/** Each target gets its own goose directory, including concurrent migration runs. */
export async function withReplicatedRollupMigrations<T>({
  directory,
  run,
}: {
  directory: string;
  run: (directory: string) => Promise<T>;
}): Promise<T> {
  const temporary = await mkdtemp(join(tmpdir(), "langwatch-replicated-goose-"));
  try {
    for (const file of await readdir(directory)) {
      const source = join(directory, file);
      const target = join(temporary, file);
      if (REBUILT_TABLES.has(file)) {
        const sql = await readFile(source, "utf8");
        await writeFile(target, replicatedRollupSql({ file, sql }));
      } else {
        await cp(source, target, { recursive: true, dereference: true });
      }
    }
    return await run(temporary);
  } finally {
    await rm(temporary, { recursive: true, force: true });
  }
}
