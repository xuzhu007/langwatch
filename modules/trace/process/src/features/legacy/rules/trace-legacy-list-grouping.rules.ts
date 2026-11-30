import type { Trace, TraceWithGuardrail } from "@langwatch/trace-contract";

import {
  mapClickHouseEvaluationToTraceEvaluation,
  type ClickHouseEvaluationRunRow,
} from "../../../rules/trace-evaluation-mapping.rules.ts";

export function groupTraces(traces: Trace[], groupBy?: string): Trace[][] {
  if (!groupBy || groupBy === "none") return traces.map((trace) => [trace]);
  const groups = new Map<string, Trace[]>();
  for (const trace of traces) {
    let key: string | null = null;
    if (groupBy === "user_id") key = trace.metadata.user_id ?? null;
    else if (groupBy === "thread_id") key = trace.metadata.thread_id ?? null;
    // No grouping key: each trace is its own group.
    if (key) groups.set(key, [...(groups.get(key) ?? []), trace]);
    else groups.set(trace.trace_id, [trace]);
  }
  return Array.from(groups.values());
}

export function withGuardrails(traces: Trace[]): TraceWithGuardrail[] {
  return traces.map((trace) => ({ ...trace, lastGuardrail: void 0, annotations: void 0 }));
}

export function groupEvaluationsByTrace({
  traceIds,
  evalRows,
}: {
  traceIds: string[];
  evalRows: ClickHouseEvaluationRunRow[];
}): Record<string, ReturnType<typeof mapClickHouseEvaluationToTraceEvaluation>[]> {
  const grouped: Record<string, ReturnType<typeof mapClickHouseEvaluationToTraceEvaluation>[]> = {};
  for (const id of traceIds) grouped[id] = [];
  for (const row of evalRows) {
    if (row.TraceId && grouped[row.TraceId]) {
      grouped[row.TraceId]!.push(mapClickHouseEvaluationToTraceEvaluation(row));
    }
  }
  return grouped;
}
