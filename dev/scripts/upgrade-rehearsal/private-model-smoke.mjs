// Run inside the app container. Two names lead to the same private address.
// NLP trusts private-model for chat. LangEvals has its own list and trusts only app.
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { once } from "node:events";
import { createServer } from "node:http";

const secret = process.env.LANGWATCH_NLP_INTERNAL_SECRET;
assert.ok(secret, "Missing the internal NLP credential");
assert.equal(process.env.LANGWATCH_NLP_SERVICE, "http://langwatch_nlp:5561");

const credential = "sk-test-" + randomUUID();
const judgeCredential = "sk-test-" + randomUUID();
const model = "internal-model-x1";
const judge = "internal-team/unlisted-judge";
const calls = [];
const server = createServer(async (request, response) => {
  const chunks = [];
  for await (const chunk of request) {
    chunks.push(chunk);
  }
  const body = JSON.parse(Buffer.concat(chunks));
  const isJudge = body.model === judge;
  calls.push({
    path: request.url,
    method: request.method,
    authorized:
      request.headers.authorization === "Bearer " + (isJudge ? judgeCredential : credential),
    internalSecretForwarded: Boolean(request.headers["x-langwatch-nlp-secret"]),
    model: body.model,
  });
  const decision = {
    id: "call_offline",
    type: "function",
    function: {
      name: "identify_intent",
      arguments: JSON.stringify({ intent: "refund", confidence: 0.9 }),
    },
  };
  response.writeHead(200, { "Content-Type": "application/json" });
  response.end(
    JSON.stringify({
      id: "chatcmpl-offline",
      object: "chat.completion",
      created: Math.floor(Date.now() / 1000),
      model: body.model,
      choices: [
        {
          index: 0,
          message: isJudge
            ? { role: "assistant", content: null, tool_calls: [decision] }
            : { role: "assistant", content: "ok" },
          finish_reason: isJudge ? "tool_calls" : "stop",
        },
      ],
      usage: { prompt_tokens: 1, completion_tokens: 1, total_tokens: 2 },
    }),
  );
});

function chat(host) {
  return fetch(process.env.LANGWATCH_NLP_SERVICE + "/go/proxy/v1/chat/completions", {
    method: "POST",
    signal: AbortSignal.timeout(15000),
    headers: {
      "Content-Type": "application/json",
      "X-LangWatch-NLP-Secret": secret,
      "x-litellm-api_base": `http://${host}:${server.address().port}/v1`,
      "x-litellm-api_key": credential,
      "x-litellm-model": "openai/" + model,
    },
    body: JSON.stringify({
      model: "openai/" + model,
      messages: [{ role: "user", content: "ping" }],
      max_tokens: 1,
    }),
  });
}

async function evaluate(host) {
  const response = await fetch("http://langevals:5562/langevals/off_topic/evaluate", {
    method: "POST",
    signal: AbortSignal.timeout(60000),
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      data: [{ input: "Where is my refund?" }],
      settings: {
        model: "openai/" + judge,
        allowed_topics: [{ topic: "refund", description: "Refund questions" }],
      },
      env: {
        OPENAI_BASE_URL: `http://${host}:${server.address().port}/v1`,
        OPENAI_API_KEY: judgeCredential,
      },
    }),
  });
  assert.equal(response.status, 200);
  const results = await response.json();
  assert.equal(results.length, 1);
  return results[0];
}

server.listen(0, "private-model");
try {
  await once(server, "listening");
  const accepted = await chat("private-model");
  assert.equal(accepted.status, 200, "The allowlisted model must answer");
  assert.equal((await accepted.json()).choices[0].message.content, "ok");
  const refused = await chat("app");
  assert.equal(refused.status, 400, "The workflow app:5560 rule must not grant other ports");
  assert.match(await refused.text(), /customer endpoint address is not allowed/);
  const verdict = await evaluate("app");
  assert.equal(verdict.status, "processed");
  assert.equal(verdict.passed, true);
  assert.equal(verdict.cost, null);
  const blocked = await evaluate("private-model");
  assert.equal(blocked.status, "error");
  assert.match(blocked.details, /private or local address/);
  assert.deepEqual(calls, [
    {
      path: "/v1/chat/completions",
      method: "POST",
      authorized: true,
      internalSecretForwarded: false,
      model,
    },
    {
      path: "/v1/chat/completions",
      method: "POST",
      authorized: true,
      internalSecretForwarded: false,
      model: judge,
    },
  ]);
  console.log(
    "PASS private model chat, unlisted LangEvals judge, distinct credentials and independent host allowlists",
  );
} finally {
  server.close();
  server.closeAllConnections();
}
