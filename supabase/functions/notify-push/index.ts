// notify-push: sends the unsent rows of user_notifications to phones.
//
// Called with the service role only (a Database Webhook on insert into
// user_notifications, or a schedule). Nothing to send to, or no push
// credentials yet: the rows stay in the table and the app still shows them
// as unread dots, so nothing is lost.
//
// Secrets (Supabase → Edge Functions → Secrets), none of them in the repo:
//   FCM_SERVICE_ACCOUNT  the Firebase service-account JSON (Android, iPhone)
//   HMS_APP_ID, HMS_CLIENT_SECRET  Huawei Push Kit (Huawei phones)
//
// The push says only what kind of thing happened and the topic, never the
// farmer's name, place or question. A pest alert (4.2) names neither the pest
// nor the case: the farmer opens the map in the app to see it.

import { createClient } from "npm:@supabase/supabase-js@2.45.4";

type Note = {
  id: string;
  user_id: string;
  kind: "consult_new" | "consult_claimed" | "consult_reply" | "pest_nearby";
  consultation_id: string | null;
  topic: string | null;
};
type Token = { token: string; user_id: string; platform: "fcm" | "hms"; locale: "ar" | "en" };

const TEXT = {
  ar: {
    consult_new: ["استشارة جديدة", "مزارع ينتظر رأي مهندس: {topic}"],
    consult_claimed: ["مهندس استلم سؤالك", "سيرد عليك قريباً: {topic}"],
    consult_reply: ["رد جديد", "رسالة جديدة في استشارة: {topic}"],
    pest_nearby: ["إصابة مؤكدة في ولايتك", "افحص مزرعتك، وافتح خريطة الإصابات لترى الآفة وطرق الوقاية"],
  },
  en: {
    consult_new: ["New consultation", "A farmer is waiting for an engineer: {topic}"],
    consult_claimed: ["An engineer took your question", "You will get a reply soon: {topic}"],
    consult_reply: ["New reply", "New message in a consultation: {topic}"],
    pest_nearby: ["Confirmed infestation in your wilayat", "Check your farm, and open the infestation map to see the pest and how to prevent it"],
  },
} as const;

const TOPIC: Record<string, { ar: string; en: string }> = {
  diagnosis: { ar: "تشخيص آفة أو مرض", en: "pest or disease diagnosis" },
  irrigation: { ar: "الري", en: "irrigation" },
  fertilizer: { ar: "التسميد", en: "fertilizer" },
  spray: { ar: "الرش", en: "spraying" },
  other: { ar: "سؤال عام", en: "general question" },
};

export function message(n: Pick<Note, "kind" | "topic">, locale: "ar" | "en") {
  const [title, body] = TEXT[locale][n.kind];
  const topic = (TOPIC[n.topic ?? "other"] ?? TOPIC.other)[locale];
  return { title, body: body.replace("{topic}", topic) };
}

function role(req: Request): string | null {
  const jwt = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  try {
    const part = jwt.split(".")[1].replace(/-/g, "+").replace(/_/g, "/");
    return JSON.parse(atob(part)).role ?? null;
  } catch {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Firebase Cloud Messaging (HTTP v1): a short-lived OAuth token from the
// service account, signed here with its private key.

const b64url = (b: ArrayBuffer | Uint8Array | string) =>
  btoa(typeof b === "string" ? b : String.fromCharCode(...new Uint8Array(b as ArrayBuffer)))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

async function fcmAccessToken(sa: { client_email: string; private_key: string }): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claim}`));
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${header}.${claim}.${b64url(sig)}`,
    }),
  });
  if (!res.ok) throw new Error(`fcm_auth_${res.status}`);
  return (await res.json()).access_token;
}

async function hmsAccessToken(appId: string, secret: string): Promise<string> {
  const res = await fetch("https://oauth-login.cloud.huawei.com/oauth2/v3/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "client_credentials", client_id: appId, client_secret: secret }),
  });
  if (!res.ok) throw new Error(`hms_auth_${res.status}`);
  return (await res.json()).access_token;
}

// ---------------------------------------------------------------------------

Deno.serve(async (req) => {
  if (role(req) !== "service_role") return Response.json({ error: "forbidden" }, { status: 403 });

  const fcmJson = Deno.env.get("FCM_SERVICE_ACCOUNT");
  const hmsId = Deno.env.get("HMS_APP_ID");
  const hmsSecret = Deno.env.get("HMS_CLIENT_SECRET");
  if (!fcmJson && !(hmsId && hmsSecret)) return Response.json({ error: "not_configured" }, { status: 503 });

  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });
  const since = new Date(Date.now() - 24 * 3600 * 1000).toISOString();
  const { data: notes, error } = await db
    .from("user_notifications")
    .select("id, user_id, kind, consultation_id, topic")
    .is("push_sent_at", null).is("push_error", null).is("read_at", null)
    .gte("created_at", since).order("created_at").limit(200);
  if (error) return Response.json({ error: "db" }, { status: 500 });
  if (!notes?.length) return Response.json({ sent: 0 });

  const users = [...new Set(notes.map((n) => n.user_id))];
  const { data: tokens } = await db.from("device_tokens").select("token, user_id, platform, locale").in("user_id", users);
  const byUser = new Map<string, Token[]>();
  for (const t of (tokens ?? []) as Token[]) byUser.set(t.user_id, [...(byUser.get(t.user_id) ?? []), t]);

  let fcm: { token: string; project: string } | null = null;
  let hms: string | null = null;
  try {
    if (fcmJson) {
      const sa = JSON.parse(fcmJson);
      fcm = { token: await fcmAccessToken(sa), project: sa.project_id };
    }
    if (hmsId && hmsSecret) hms = await hmsAccessToken(hmsId, hmsSecret);
  } catch (e) {
    return Response.json({ error: String((e as Error).message) }, { status: 502 });
  }

  const dead: string[] = [];
  let sent = 0;
  for (const n of notes as Note[]) {
    const targets = byUser.get(n.user_id) ?? [];
    let ok = false;
    let err = targets.length ? "no_credentials_for_platform" : "no_device";
    for (const t of targets) {
      const { title, body } = message(n, t.locale);
      // FCM data values must be strings: leave out what a pest alert lacks.
      const data: Record<string, string> = { kind: n.kind };
      if (n.consultation_id) data.consultation_id = n.consultation_id;
      let res: Response | null = null;
      if (t.platform === "fcm" && fcm) {
        res = await fetch(`https://fcm.googleapis.com/v1/projects/${fcm.project}/messages:send`, {
          method: "POST",
          headers: { authorization: `Bearer ${fcm.token}`, "content-type": "application/json" },
          body: JSON.stringify({ message: { token: t.token, notification: { title, body }, data } }),
        });
        if (res.status === 404) dead.push(t.token); // the app was removed
      } else if (t.platform === "hms" && hms) {
        res = await fetch(`https://push-api.cloud.huawei.com/v1/${hmsId}/messages:send`, {
          method: "POST",
          headers: { authorization: `Bearer ${hms}`, "content-type": "application/json" },
          body: JSON.stringify({
            message: { token: [t.token], data: JSON.stringify(data), android: { notification: { title, body, click_action: { type: 3 } } } },
          }),
        });
      }
      if (res?.ok) ok = true;
      else if (res) err = `http_${res.status}`;
    }
    if (ok) sent++;
    await db.from("user_notifications").update(ok ? { push_sent_at: new Date().toISOString() } : { push_error: err })
      .eq("id", n.id);
  }
  if (dead.length) await db.from("device_tokens").delete().in("token", dead);
  return Response.json({ sent, of: notes.length });
});
