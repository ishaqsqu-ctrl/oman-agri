// PLAN 3.3: the smart advisor's server side.
//
// Holds the Anthropic key (Supabase secret ANTHROPIC_API_KEY) and the fixed
// system prompt and tool list. The app runs the tools itself, on the phone,
// with the tested calculation engine (CLAUDE.md rule 1), and sends their
// results back in the next request. One request = one model turn.
//
// Nothing the farmer writes is stored here; only a daily request count.

import Anthropic from "npm:@anthropic-ai/sdk@1.14.0";
import { createClient } from "npm:@supabase/supabase-js@2.119.2";
import promptFile from "./prompt.json" with { type: "json" };
import toolsFile from "./tools.json" with { type: "json" };

const MODEL = "claude-opus-5-5";
const DAILY_LIMIT = Number(Deno.env.get("ADVISOR_DAILY_LIMIT") ?? "60");
const MAX_MESSAGES = 80;
const MAX_BODY_BYTES = 300_000;

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function reply(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

/** Today in Oman (Asia/Muscat, UTC+4), for the system prompt. */
function omanToday(): string {
  return new Date(Date.now() + 4 * 3600_000).toISOString().slice(0, 10);
}

const tools = toolsFile as unknown as Anthropic.Beta.BetaTool[];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });

  const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
  if (!apiKey) return reply(503, { error: "not_configured" });

  // Signed-in users only; the quota is counted per user.
  const auth = req.headers.get("Authorization") ?? "";
  const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: auth } },
  });
  const { data: userData } = await supabase.auth.getUser();
  if (!userData?.user) return reply(401, { error: "sign_in_required" });

  const raw = await req.text();
  if (raw.length > MAX_BODY_BYTES) return reply(413, { error: "too_long" });
  let body: { messages?: unknown; locale?: string };
  try {
    body = JSON.parse(raw);
  } catch {
    return reply(400, { error: "bad_json" });
  }
  const messages = body.messages;
  if (!Array.isArray(messages) || messages.length === 0 || messages.length > MAX_MESSAGES) {
    return reply(400, { error: "bad_messages" });
  }
  for (const m of messages) {
    const role = (m as { role?: unknown })?.role;
    if (role !== "user" && role !== "assistant") return reply(400, { error: "bad_role" });
  }

  const { data: left, error: quotaError } = await supabase.rpc("advisor_take_quota", { p_limit: DAILY_LIMIT });
  if (quotaError) return reply(500, { error: "quota_check_failed" });
  if (left === null || left < 0) return reply(429, { error: "daily_limit" });

  const client = new Anthropic({ apiKey });
  const language = body.locale === "en" ? "English" : "Arabic";
  try {
    const response = await client.beta.messages.create({
      model: MODEL,
      max_tokens: 16000,
      // Opus 5.5 always thinks; effort sets how much. Its default is medium,
      // set explicitly so a later default change does not move it.
      output_config: { effort: "medium" },
      // On a safety refusal of an ordinary request, Anthropic re-runs it on
      // a fallback model in the same call (owner can remove this line).
      betas: ["server-side-fallback-2026-07-01"],
      fallbacks: "default",
      // Prompt caching: tools + system are the same for every farmer.
      cache_control: { type: "ephemeral" },
      system: [
        { type: "text", text: (promptFile as { system: string }).system },
        { type: "text", text: `Today in Oman: ${omanToday()}. The app is set to ${language}.` },
      ],
      tools,
      messages: messages as Anthropic.Beta.BetaMessageParam[],
    });
    return reply(200, {
      content: response.content,
      stop_reason: response.stop_reason,
      quota_left: left,
      usage: {
        input_tokens: response.usage.input_tokens,
        output_tokens: response.usage.output_tokens,
        cache_read_input_tokens: response.usage.cache_read_input_tokens,
      },
    });
  } catch (e) {
    if (e instanceof Anthropic.RateLimitError) return reply(503, { error: "busy" });
    if (e instanceof Anthropic.AuthenticationError) return reply(503, { error: "not_configured" });
    if (e instanceof Anthropic.BadRequestError) return reply(400, { error: "rejected", detail: e.message });
    if (e instanceof Anthropic.APIError) return reply(502, { error: "upstream", status: e.status });
    return reply(502, { error: "unreachable" });
  }
});
