import { handle } from "./handler.mjs";

const keys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}");
const config = {
  url: Deno.env.get("SUPABASE_URL"),
  publishableKey: keys.default ?? Deno.env.get("SUPABASE_ANON_KEY"),
  geminiKey: Deno.env.get("GEMINI_API_KEY"),
};

Deno.serve((request) => handle(request, config));
