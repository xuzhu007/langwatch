import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
  createWire,
  findProjectId,
  runSmoke,
  sessionCookieFrom,
  smokeSteps,
} from "../migration-compat-smoke/smoke.mjs";

const APP = "http://localhost:5560";

/** A fake old image: answers each route the smoke speaks, and records the calls. */
function fakeImage({ refuse, format = "superjson" } = {}) {
  const calls = [];
  const trpc = (json) => ({ result: { data: format === "plain" ? json : { json } } });
  let grantExists = false;
  const answers = {
    "/api/auth/sign-in/email": () => ({ token: "t" }),
    "/api/auth/get-session": () => ({ user: { id: "user_1" } }),
    "/api/trpc/onboarding.initializeOrganization": () =>
      trpc({ organizationId: "org_1", teamId: "team_1" }),
    "/api/trpc/project.create": () => trpc({ success: true, projectSlug: "compat-second" }),
    "/api/trpc/organization.getAll": () =>
      trpc([{ teams: [{ projects: [{ id: "project_1", slug: "compat-second" }] }] }]),
    "/api/trpc/project.getProjectAPIKey": () => trpc({ apiKey: "sk-lw-compat" }),
    "/api/collector": () => ({ message: "Trace received successfully." }),
    "/api/traces/search": () => ({ traces: [], pagination: { totalHits: 0 } }),
    "/api/trpc/annotation.create": () => trpc({ id: "annotation_1" }),
    "/api/trpc/annotation.getByTraceId": () => trpc([{ id: "annotation_1" }]),
    "/api/trpc/slackIntegration.create": () => trpc({ id: "slack_1" }),
    "/api/trpc/slackIntegration.delete": () => trpc({ deleted: true }),
    "/api/trpc/connectedBilling.get": () => trpc({ contract: null }),
    "/api/trpc/apiKey.create": () => trpc({ token: "sk-lw-compat" }),
    "/api/trpc/authz.createGrant": () => {
      grantExists = true;
      return trpc({ id: "grant_1" });
    },
    "/api/trpc/authz.listGrants": () =>
      trpc({ grants: grantExists ? [{ id: "grant_1" }] : [], nextCursor: null }),
    "/api/trpc/authz.revokeGrant": () => {
      grantExists = false;
      return trpc({ id: "grant_1", revoked: true });
    },
    "/api/trpc/roleBinding.create": () => trpc({ id: "binding_1" }),
    "/api/trpc/roleBinding.delete": () => trpc({ success: true }),
  };
  const fetchImpl = async (url, init = {}) => {
    const { pathname } = new URL(url);
    calls.push({ pathname, init });
    if (pathname === refuse) {
      return new Response(
        JSON.stringify({ error: { json: { message: "column does not exist" } } }),
        {
          status: 500,
        },
      );
    }
    if (
      format === "plain" &&
      [
        "/api/trpc/project.getProjectAPIKey",
        "/api/trpc/roleBinding.create",
        "/api/trpc/roleBinding.delete",
      ].includes(pathname)
    ) {
      return new Response("not found", { status: 404 });
    }
    const answer = answers[pathname];
    if (!answer) return new Response("not found", { status: 404 });
    const headers = new Headers();
    if (pathname === "/api/auth/sign-in/email") {
      headers.append("set-cookie", "better-auth.session_token=abc.def; Path=/; HttpOnly");
    }
    return new Response(JSON.stringify(answer()), { status: 200, headers });
  };
  return { calls, fetchImpl };
}

const context = () => ({ label: "floor", email: "compat-floor@example.com", password: "pw" });

void describe("the smoke against an old image", () => {
  void it("requires the specific off-Cloud billing response and continues to grant revocation", async () => {
    const image = fakeImage({ format: "plain" });
    const billingRoute = "/api/trpc/connectedBilling.get";
    const test = async (response) => {
      const wire = createWire({
        appBase: APP,
        format: "plain",
        fetchImpl: (url, init) =>
          new URL(url).pathname === billingRoute ? response : image.fetchImpl(url, init),
      });
      return runSmoke({
        steps: smokeSteps({ isSaas: false }),
        wire,
        ctx: context(),
        log: () => {},
      });
    };
    const refusal = (code) =>
      new Response(JSON.stringify({ error: { data: { error: { code } } } }), { status: 403 });
    const offCloud = await test(refusal("connected_billing_unavailable"));
    assert.equal(offCloud.failed, null);
    assert.equal(offCloud.passed.at(-1), "revoke a binding");
    for (const response of [refusal("forbidden"), new Response("{}")]) {
      const { failed } = await test(response);
      assert.match(failed?.detail, /expected 403 connected_billing_unavailable/);
    }
  });

  /** @scenario "The old images pass an HTTP smoke on the schema head migrated" */
  void it("completes the 3.21 smoke using its grants API and verifies revocation", async () => {
    const image = fakeImage({ format: "plain" });
    const wire = createWire({ appBase: APP, fetchImpl: image.fetchImpl, format: "plain" });
    const result = await runSmoke({ steps: smokeSteps(), wire, ctx: context(), log: () => {} });
    assert.equal(result.failed, null);
    assert.equal(result.passed.length, 9);
    const create = image.calls.find((call) => call.pathname === "/api/trpc/authz.createGrant");
    assert.deepEqual(JSON.parse(create.init.body), {
      organizationId: "org_1",
      grant: {
        principal: { type: "user", id: "user_1" },
        roleId: "viewer",
        scope: { type: "project", id: "project_1" },
      },
    });
    assert.equal(
      image.calls.filter((call) => call.pathname === "/api/trpc/authz.listGrants").length,
      2,
    );
    const revoke = image.calls.find((call) => call.pathname === "/api/trpc/authz.revokeGrant");
    assert.deepEqual(JSON.parse(revoke.init.body), { organizationId: "org_1", grantId: "grant_1" });
    assert.ok(!image.calls.some((call) => call.pathname.startsWith("/api/trpc/roleBinding.")));
  });

  /** @scenario "The old images pass an HTTP smoke on the schema head migrated" */
  void it("mints a scoped service key on the plain JSON API", async () => {
    const calls = [];
    const wire = createWire({
      appBase: APP,
      format: "plain",
      fetchImpl: async (url, init) => {
        calls.push({ url, init });
        return new Response(JSON.stringify({ result: { data: { token: "minted-key" } } }));
      },
    });
    assert.equal(
      await wire.projectKey({ organizationId: "org", projectId: "project" }),
      "minted-key",
    );
    assert.equal(new URL(calls[0].url).pathname, "/api/trpc/apiKey.create");
    assert.deepEqual(JSON.parse(calls[0].init.body), {
      organizationId: "org",
      name: "Upgrade rehearsal",
      keyType: "service",
      permissionMode: "all",
      bindings: [{ role: "ADMIN", scopeType: "PROJECT", scopeId: "project" }],
    });
  });

  /** @scenario "The old images pass an HTTP smoke on the schema head migrated" */
  void it("uses plain JSON for 3.21+ without unwrapping application json fields", async () => {
    const calls = [];
    const fetchImpl = async (url, init) => {
      calls.push({ url, init });
      return new Response(JSON.stringify({ result: { data: { json: "application value" } } }));
    };
    const wire = createWire({ appBase: APP, fetchImpl, format: "plain" });
    assert.deepEqual(await wire.query({ path: "example.get", input: { projectId: "p" } }), {
      json: "application value",
    });
    assert.deepEqual(JSON.parse(new URL(calls[0].url).searchParams.get("input")), {
      projectId: "p",
    });
    await wire.mutate({ path: "example.set", input: { projectId: "p" } });
    assert.deepEqual(JSON.parse(calls[1].init.body), { projectId: "p" });
    assert.equal(calls.length, 2);
  });

  /** @scenario "The old images pass an HTTP smoke on the schema head migrated" */
  void it("signs in, writes and reads through every surface the plan names, in order", async () => {
    const image = fakeImage();
    const wire = createWire({ appBase: APP, fetchImpl: image.fetchImpl });
    const { passed, failed } = await runSmoke({
      steps: smokeSteps(),
      wire,
      ctx: context(),
      log: () => {},
    });
    assert.equal(failed, null);
    assert.deepEqual(passed, [
      "sign in",
      "create the organisation",
      "create a project",
      "ingest a trace",
      "list traces",
      "annotate",
      "delete a Slack connection",
      "open the connected-billing overview",
      "revoke a binding",
    ]);
    const signedIn = image.calls.filter((call) => call.pathname.startsWith("/api/trpc/"));
    assert.ok(
      signedIn.every((call) => call.init.headers.Cookie === "better-auth.session_token=abc.def"),
    );
    const keyed = image.calls.filter((call) =>
      ["/api/collector", "/api/traces/search"].includes(call.pathname),
    );
    assert.ok(keyed.every((call) => call.init.headers["X-Auth-Token"] === "sk-lw-compat"));
  });

  /** @scenario "A smoke step the old image refuses fails the job and names the step" */
  void it("stops at the first refusal and names the step and the answer", async () => {
    const image = fakeImage({ refuse: "/api/trpc/annotation.create" });
    const wire = createWire({ appBase: APP, fetchImpl: image.fetchImpl });
    const { passed, failed } = await runSmoke({
      steps: smokeSteps(),
      wire,
      ctx: context(),
      log: () => {},
    });
    assert.equal(failed?.name, "annotate");
    assert.match(
      failed.detail,
      /mutation annotation\.create answered 500: .*column does not exist/,
    );
    assert.equal(passed.at(-1), "list traces");
    assert.ok(!image.calls.some((call) => call.pathname.startsWith("/api/trpc/slackIntegration")));
  });

  void it("reads a tRPC error envelope on a 200 as a refusal", async () => {
    const fetchImpl = async () =>
      new Response(JSON.stringify({ error: { json: { code: -32603 } } }), { status: 200 });
    const wire = createWire({ appBase: APP, fetchImpl });
    await assert.rejects(wire.query({ path: "connectedBilling.get", input: {} }), /answered 200/);
  });
});

void describe("reading the old image's answers", () => {
  void it("takes the session cookie with or without the secure prefix", () => {
    assert.equal(
      sessionCookieFrom({
        setCookies: ["other=1", "__Secure-better-auth.session_token=x.y; Path=/"],
      }),
      "__Secure-better-auth.session_token=x.y",
    );
    assert.equal(sessionCookieFrom({ setCookies: ["other=1"] }), null);
  });

  void it("finds a project by slug in any team", () => {
    const organizations = [
      { teams: [{ projects: [] }, { projects: [{ id: "p2", slug: "two" }] }] },
    ];
    assert.equal(findProjectId({ organizations, slug: "two" }), "p2");
    assert.equal(findProjectId({ organizations, slug: "three" }), null);
  });
});
