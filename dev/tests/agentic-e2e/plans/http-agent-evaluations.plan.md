# HTTP agent evaluations in the experiment workbench

The two [HTTP agent scenarios](../../../../specs/experiments-v3/http-agent-support.feature) use a real browser, API, worker, NLP engine and LangEvals. Each test creates a fresh test account and project so saved experiments and agents stay out of the shared project. The HTTP target is a local fixture.

## Run the tests

Use a disposable self-hosted stack with the API, worker, LangEvals and NLP running. The API and worker must share the NLP service URL and internal secret. Run the test process and NLP in the same network namespace so the NLP service can reach the test's loopback port. The CI job builds NLP from this checkout, enables local address blocking and allows the loopback host for this job only. Keep production access rules separate.

Run this command from the repository root with the test database and Redis configured for that stack. Set `LANGWATCH_E2E_BASE_URL` to its application origin.

```sh
pnpm --filter langwatch-e2e-tests exec playwright test --project=chromium tests/evaluations-v3
```

## Full evaluation

[The full evaluation test](../tests/evaluations-v3/http-agent-full-evaluation.spec.ts) opens `/{project}/experiments`, creates a workbench and adds an HTTP agent. It blocks the editor's default CDN and checks the loader came from the application origin. The [test fixture](../tests/evaluations-v3/steps.ts) binds an ephemeral port on `127.0.0.1`. The agent posts `{"data":"{{input}}"}` to `/post` and extracts `$.json.data` from the response.

Set both input and expected output to `hello`, `world` and `test123` in three rows. Add an Exact Match Evaluator and click **Run**. Verify one request per row, the three echoed outputs, a **Passed** result on each evaluator and a **100%** score in the header.

## Single cell re-execution

[The re-execution test](../tests/evaluations-v3/http-agent-cell-rerun.spec.ts) first runs its own three rows. Change the second input to `modified`, leave its expected output as `world` and run only that cell.

The fixture holds the new request while the test checks the running state. The first and last outputs and timings must stay unchanged throughout. Release the response, verify the second output is `modified` and the evaluator says **Failed**, then confirm the rounded score is **67%**. The fixture must have received exactly one additional request.
