import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { describe, it } from "node:test";
import { fileURLToPath } from "node:url";

const script = fileURLToPath(new URL("../load-fork-images.sh", import.meta.url));
const commit = "a".repeat(40);
const services = ["langwatch", "langwatch_nlp", "langevals"];
const archive = (service) => `${service}-3.37.0.tar.gz`;
const folder = (service) => `${service}-self-hosted-3.37.0`;

function artifacts(t) {
  const root = mkdtempSync(join(tmpdir(), "fork images "));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  for (const service of services) {
    const dir = join(root, folder(service));
    mkdirSync(dir);
    const digest = createHash("sha256").update(service).digest("hex");
    writeFileSync(join(dir, archive(service)), service);
    writeFileSync(join(dir, "SHA256SUMS"), `${digest}  ${archive(service)}\n`);
    writeFileSync(join(dir, "SOURCE_COMMIT"), commit + "\n");
  }
  const log = join(root, "calls");
  writeFileSync(log, "");
  writeFileSync(join(root, "docker"), '#!/bin/sh\nprintf "%s\\n" "$*" >> "$CALLS"\n', {
    mode: 0o755,
  });
  return {
    last: join(root, folder("langevals")),
    calls: () => readFileSync(log, "utf8").trim(),
    run: (...args) =>
      spawnSync("bash", [script, ...args, root, commit], {
        encoding: "utf8",
        env: { ...process.env, PATH: `${root}:${process.env.PATH}`, CALLS: log },
      }),
  };
}

void describe("offline image importer", () => {
  /** @scenario "The offline importer verifies all three images before replacing any Docker tag" */
  void it("detects a mixed commit, corruption or a missing final archive before the first load", (t) => {
    const { run, calls, last } = artifacts(t);
    writeFileSync(join(last, "SOURCE_COMMIT"), "b".repeat(40));
    const mixed = run();
    assert.equal(mixed.status, 1);
    assert.match(mixed.stderr, /Wrong commit for langevals/);
    writeFileSync(join(last, "SOURCE_COMMIT"), commit);
    const file = join(last, archive("langevals"));
    writeFileSync(file, "incomplete");
    const corrupt = run();
    assert.equal(corrupt.status, 1);
    assert.match(corrupt.stderr, /Checksum mismatch for langevals/);
    rmSync(file);
    const missing = run();
    assert.equal(missing.status, 1);
    assert.match(missing.stderr, /Missing or empty langevals/);
    assert.equal(calls(), "");
  });

  /** @scenario "The offline importer verifies all three images before replacing any Docker tag" */
  void it("can stop after verification or load each archive and inspect all three tags", (t) => {
    const { run, calls } = artifacts(t);
    const verified = run("--verify-only");
    assert.equal(verified.status, 0, verified.stderr);
    assert.equal(calls(), "");
    const loaded = run();
    assert.equal(loaded.status, 0, loaded.stderr);
    assert.deepEqual(calls().split("\n"), [
      ...services.map((service) => `load -i ${folder(service)}/${archive(service)}`),
      "image inspect --format {{.Id}} langwatch-fork:3.37.0 langwatch-fork-langwatch_nlp:3.37.0 langwatch-fork-langevals:3.37.0",
    ]);
  });
});
