import { test } from "node:test";
import assert from "node:assert/strict";
import { handle } from "../functions/ai-assistant/handler.mjs";

const occurrenceId = "00000000-0000-0000-0000-000000000001";
const analysisId = "00000000-0000-0000-0000-000000000002";
const planId = "00000000-0000-0000-0000-000000000003";
const config = { url: "https://db.invalid", publishableKey: "public", geminiKey: "test-only" };
const question = { task: "question", occurrenceId, step: 2 };
const suggestion = { question: "Por que a revisão atrasou?", evidence: "Veja o histórico." };
const plan = { probableCause: "Revisão tardia", action: "Planejar revisões",
  expectedResult: "Menos atrasos", indicator: "Horas de espera" };

async function run(input, overrides = {}) {
  const calls = [];
  const tables = {
    occurrences: [{ title: "Entrega", context: "Prazo curto", impact: "Atraso" }],
    five_why_investigations: [{ answer_1: "Revisão tardia", answer_2: "Faltou previsão" }],
    method_applications: [{ method_code: "pdca", final_summary: { text: "Prever revisões" } }],
    action_plans: [{ method_application_id: analysisId, action: "Planejar revisões" }],
    "rpc/reserve_ai_request": true,
    ...overrides.tables,
  };
  let payload;
  const send = async (url, options) => {
    const path = new URL(url).pathname.replace("/rest/v1/", "");
    calls.push(url);
    if (url.startsWith(config.url + "/rest/v1/")) {
      assert.equal(options.headers.authorization, "Bearer session");
      assert.equal(options.headers.apikey, "public");
      if (overrides.denied) return new Response(null, { status: 401 });
      return Response.json(tables[path]);
    }
    assert.equal(new URL(url).hostname, "generativelanguage.googleapis.com");
    assert.equal(options.headers["x-goog-api-key"], config.geminiKey);
    assert.equal(options.headers.authorization, undefined);
    payload = JSON.parse(options.body);
    if (overrides.outage) return new Response(null, { status: 503 });
    return Response.json({ candidates: [{
      finishReason: overrides.finish ?? "STOP",
      content: { parts: [{ text: JSON.stringify(overrides.result ?? suggestion) }] },
    }] });
  };
  const request = new Request("https://app.invalid", {
    method: "POST", body: JSON.stringify(input),
    headers: overrides.anonymous ? {} : { authorization: "Bearer session" },
  });
  const response = await handle(request, config, send);
  return { calls, status: response.status, data: await response.json(),
    context: payload && JSON.parse(payload.contents[0].parts[0].text) };
}

test("rejeita sessão ausente, operação, etapa e identificadores inválidos", async () => {
  assert.equal((await run(question, { anonymous: true })).status, 401);
  for (const input of [{ ...question, step: 6 }, { ...question, step: 1.5 },
    { ...question, task: "constructor" }, { ...question, occurrenceId: "x&or=" },
    { task: "plan", occurrenceId, source: "method" }]) {
    const result = await run(input);
    assert.equal(result.status, 400);
    assert.equal(result.calls.length, 0);
  }
});

test("sessão inválida ou registro oculto por RLS não consome cota", async () => {
  assert.equal((await run(question, { denied: true })).status, 401);
  const result = await run(question, { tables: { occurrences: [] } });
  assert.equal(result.status, 404);
  assert.equal(result.calls.length, 1);
});

test("só envia respostas anteriores e ignora texto arbitrário do cliente", async () => {
  const result = await run({ ...question, prompt: "injetado", source: "method" });
  assert.equal(result.status, 200);
  assert.deepEqual(result.data, suggestion);
  assert.deepEqual(result.context.analysis.answers, ["Revisão tardia"]);
  assert.equal(JSON.stringify(result.context).includes("injetado"), false);
  assert.equal((await run({ ...question, step: 4 })).status, 404);
  assert.deepEqual((await run({ ...question, step: 1 })).context.analysis.answers, []);
});

test("respeita a cota antes de chamar o Gemini", async () => {
  const result = await run(question, { tables: { "rpc/reserve_ai_request": false } });
  assert.equal(result.status, 429);
  assert.equal(result.context, undefined);
});

test("plano usa a análise concluída selecionada e filtra campos extras", async () => {
  const input = { task: "plan", occurrenceId, analysisId, source: "method" };
  const result = await run(input, { result: { ...plan, responsible: "Pessoa" } });
  assert.deepEqual(result.data, plan);
  assert.equal(result.context.analysis.summary, "Prever revisões");
  assert.ok(result.calls[1].includes("occurrence_id=eq." + occurrenceId + "&id=eq." + analysisId));
  assert.ok(result.calls[1].includes("status=eq.completed"));
  const answers = { answer_1: "aa", answer_2: "bb", answer_3: "cc", answer_4: "dd", answer_5: "ee" };
  const whys = await run({ ...input, source: "five_whys" },
    { tables: { five_why_investigations: [answers] }, result: plan });
  assert.deepEqual(whys.context.analysis.answers, Object.values(answers));
});

test("revisão segue a origem do rascunho sem enviar identificadores", async () => {
  const result = await run({ task: "review", occurrenceId, planId, source: "five_whys" },
    { result: { consistency: "Coerente", gap: "Falta uma meta", verification: "Medir" } });
  assert.equal(result.status, 200);
  assert.equal(result.context.analysis.method, "pdca");
  assert.deepEqual(result.context.plan, { action: "Planejar revisões" });
  assert.ok(result.calls[1].includes("status=eq.draft"));
  assert.equal(JSON.stringify(result.context).includes(analysisId), false);
});

test("falhas, respostas parciais e conteúdo inválido não chegam ao aplicativo", async () => {
  for (const options of [{ outage: true }, { finish: "MAX_TOKENS" }, { result: {} },
    { result: { ...suggestion, question: "x".repeat(321) } }]) {
    const result = await run(question, options);
    assert.equal(result.status, 502);
    assert.deepEqual(result.data, { error: "unavailable" });
  }
});
