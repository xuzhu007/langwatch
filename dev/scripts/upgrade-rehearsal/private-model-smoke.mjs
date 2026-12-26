// Run inside the app container. Two names lead to the same private address.
// Only the dedicated model host is trusted for chat completions.
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { once } from "node:events";
import { createServer } from "node:http";

const secret = process.env.LANGWATCH_NLP_INTERNAL_SECRET;
assert.ok(secret, "Missing the internal NLP credential");
assert.equal(process.env.LANGWATCH_NLP_SERVICE, "http://langwatch_nlp:5561");

const credential = "sk-test-" + randomUUID();
const model = "internal-model-x1";
const calls = [];
const server = createServer(async (request, response) => {
  const chunks = [];
  for await (const chunk of request) {
    chunks.push(chunk);
  }
  calls.push({
    path: request.url,
    method: request.method,
    authorized: request.headers.authorization === "Bearer " + credential,
    internalSecretForwarded: Boolean(request.headers["x-langwatch-nlp-secret"]),
    model: JSON.parse(Buffer.concat(chunks)).model,
  });
  response.writeHead(200, { "Content-Type": "application/json" });
  response.end(
    JSON.stringify({
      id: "chatcmpl-offline",
      object: "chat.completion",
      created: Math.floor(Date.now() / 1000),
      model,
      choices: [{ index: 0, message: { role: "assistant", content: "ok" }, finish_reason: "stop" }],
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

server.listen(0, "private-model");
try {
  await once(server, "listening");
  const accepted = await chat("private-model");
  assert.equal(accepted.status, 200, "The allowlisted model must answer");
  assert.equal((await accepted.json()).choices[0].message.content, "ok");
  const refused = await chat("app");
  assert.equal(refused.status, 400, "The workflow app:5560 rule must not grant other ports");
  assert.match(await refused.text(), /customer endpoint address is not allowed/);
  assert.deepEqual(calls, [
    {
      path: "/v1/chat/completions",
      method: "POST",
      authorized: true,
      internalSecretForwarded: false,
      model,
    },
  ]);
  console.log(
    "PASS private model chat, credential isolation, and refusal through a second DNS name",
  );
} finally {
  server.close();
  server.closeAllConnections();
}
