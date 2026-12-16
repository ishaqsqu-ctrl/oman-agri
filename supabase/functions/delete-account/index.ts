// Deletes the signed-in user's account and everything tied to it.
// Required by Google Play and the App Store (in-app account deletion).
//
// 1. Checks the caller's own sign-in (JWT) — a user can only delete themself.
// 2. Removes their consultation photos from storage (uid/<case>/<file>).
// 3. Deletes the auth user; the database cascades farms, consultations,
//    messages, notifications, push tokens and usage rows. Engineer
//    confirmations stay for the pest record but lose the engineer's id.
//
// The body must be {"confirm": "DELETE"} so a stray call cannot do this.
import { createClient } from "npm:@supabase/supabase-js@2.119.2";

const BUCKET = "consultation-photos";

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

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });

  const url = Deno.env.get("SUPABASE_URL")!;
  const auth = req.headers.get("Authorization") ?? "";
  const asUser = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: auth } },
  });
  const { data: userData } = await asUser.auth.getUser();
  const uid = userData?.user?.id;
  if (!uid) return reply(401, { error: "sign_in_required" });

  let body: { confirm?: string } = {};
  try {
    body = await req.json();
  } catch {
    // fall through to the check below
  }
  if (body.confirm !== "DELETE") return reply(400, { error: "confirm_required" });

  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });

  // Photos: <uid>/<case id>/<file>. List each case folder, then remove files.
  const paths: string[] = [];
  const { data: cases } = await admin.storage.from(BUCKET).list(uid, { limit: 1000 });
  for (const c of cases ?? []) {
    const { data: files } = await admin.storage.from(BUCKET).list(`${uid}/${c.name}`, { limit: 1000 });
    for (const f of files ?? []) paths.push(`${uid}/${c.name}/${f.name}`);
  }
  for (let i = 0; i < paths.length; i += 100) {
    const { error } = await admin.storage.from(BUCKET).remove(paths.slice(i, i + 100));
    if (error) return reply(500, { error: "photos_failed" });
  }

  const { error } = await admin.auth.admin.deleteUser(uid);
  if (error) return reply(500, { error: "delete_failed" });
  return reply(200, { deleted: true, photos: paths.length });
});
