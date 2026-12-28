import dns from "node:dns/promises";

import { beforeEach, vi } from "vitest";

/** What each name resolves to here; any other name has no records. */
const RECORDS: Record<string, { A?: string[]; AAAA?: string[] }> = {
  "billing.acme.test": { A: ["93.184.216.34"] },
  localhost: { A: ["127.0.0.1"], AAAA: ["::1"] },
  "127.0.0.1.nip.io": { A: ["127.0.0.1"] },
  "10.0.0.5.nip.io": { A: ["10.0.0.5"] },
  "mixed.acme.test": { A: ["93.184.216.34", "192.168.1.10"] },
  "metadata-alias.acme.test": { A: ["169.254.169.254"] },
  "agents.on-prem.acme.test": { A: ["10.1.2.3"] },
};

/** Exercise the real destination policy without depending on the machine's resolver. */
export function useA2aTargetDns() {
  beforeEach(() => {
    const resolver = vi
      .spyOn(dns, "resolve")
      .mockImplementation(async (hostname: string, rrtype: string) => {
        const records =
          rrtype === "A" || rrtype === "AAAA" ? RECORDS[hostname]?.[rrtype] : undefined;
        if (!records)
          throw Object.assign(new Error(`queryA ENOTFOUND ${hostname}`), { code: "ENOTFOUND" });
        return records;
      });
    return () => resolver.mockRestore();
  });
}
