import { readdirSync, readFileSync } from "node:fs";
import { createRequire } from "node:module";
import path from "node:path";

import type { Plugin } from "vite";

function contentType(file: string): string {
  if (file.endsWith(".css")) return "text/css";
  if (file.endsWith(".js")) return "text/javascript";
  return "text/plain";
}

/** Monaco's AMD loader resolves language modules and workers relative to its vs directory. */
export function monacoAssets(): Plugin {
  const manifest = createRequire(import.meta.url).resolve("monaco-editor/package.json");
  const { version } = JSON.parse(readFileSync(manifest, "utf8")) as { version: string };
  const root = path.dirname(manifest);
  const vs = path.join(root, "min", "vs");
  // The API serves /assets/ with immutable caching. Keep workers on the page's origin.
  const prefix = `assets/monaco-${version}`;
  const files = new Map<string, string>();
  for (const entry of readdirSync(vs, { recursive: true, withFileTypes: true })) {
    if (!entry.isFile()) continue;
    const file = path.join(entry.parentPath, entry.name);
    const name = path.relative(vs, file).split(path.sep).join("/");
    files.set(`${prefix}/vs/${name}`, file);
  }
  for (const name of ["LICENSE", "ThirdPartyNotices.txt"]) {
    files.set(`${prefix}/${name}`, path.join(root, name));
  }
  return {
    name: "langwatch-monaco-assets",
    config: () => ({ define: { __LW_MONACO_VS__: JSON.stringify(`/${prefix}/vs`) } }),
    configureServer(server) {
      server.middlewares.use((request, response, next) => {
        const name = request.url?.split("?", 1)[0]?.slice(1);
        const file = name && files.get(name);
        if (!file) return next();
        response.setHeader("Content-Type", contentType(file));
        response.end(readFileSync(file));
      });
    },
    generateBundle() {
      for (const [fileName, file] of files) {
        this.emitFile({ type: "asset", fileName, source: readFileSync(file) });
      }
    },
  };
}
