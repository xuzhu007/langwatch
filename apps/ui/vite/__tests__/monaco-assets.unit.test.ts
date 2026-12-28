/**
 * Spec: specs/self-hosting/outbound/offline-defaults.feature
 * @vitest-environment node
 */
import { readFile } from "node:fs/promises";
import { createRequire } from "node:module";
import path from "node:path";

import { createServer } from "vite";
import { describe, expect, it } from "vitest";

import { monacoAssets } from "../monaco-assets";

describe("Monaco assets", () => {
  // @scenario "The development server serves the installed editor from the application origin"
  it("serves the installed loader and CSS at their versioned URLs and excludes package sources", async () => {
    const manifest = createRequire(import.meta.url).resolve("monaco-editor/package.json");
    const { version } = JSON.parse(await readFile(manifest, "utf8")) as { version: string };
    const server = await createServer({
      appType: "custom",
      configFile: false,
      publicDir: false,
      plugins: [monacoAssets()],
      optimizeDeps: { noDiscovery: true },
      server: { host: "127.0.0.1", port: 0, watch: null, hmr: false },
    });
    try {
      await server.listen();
      const vs = `/assets/monaco-${version}/vs`;
      expect(server.config.define?.__LW_MONACO_VS__).toBe(JSON.stringify(vs));
      const url = new URL(vs + "/", server.resolvedUrls?.local[0]);
      for (const [file, type] of [
        ["loader.js", "text/javascript"],
        ["editor/editor.main.css", "text/css"],
      ] as const) {
        const response = await fetch(new URL(file + "?dev", url));
        expect(response.status).toBe(200);
        expect(response.headers.get("content-type")).toContain(type);
        expect(await response.text()).toBe(
          await readFile(path.join(path.dirname(manifest), "min/vs", file), "utf8"),
        );
      }
      expect((await fetch(new URL("../package.json", url))).status).toBe(404);
    } finally {
      await server.close();
    }
  });
});
