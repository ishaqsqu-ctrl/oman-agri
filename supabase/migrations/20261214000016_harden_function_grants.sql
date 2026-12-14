-- 016: تشديد صلاحيات الدوال (توصية فاحص أمان Supabase)
-- الزائر غير المسجّل (anon) لا يحتاج أي دالة من هذه: كل السياسات التي تستعملها لـ authenticated فقط.
-- دالة المشغّل refuse_banned_pesticide لا تُستدعى مباشرة أبداً (المشغّل يعمل دون صلاحية EXECUTE).
revoke execute on function public.is_admin() from public, anon;
revoke execute on function public.owns_farm(uuid) from public, anon;
revoke execute on function public.owns_plot(uuid) from public, anon;
revoke execute on function public.owns_schedule(uuid) from public, anon;
revoke execute on function public.knowledge_status_counts() from public, anon;
revoke execute on function public.publish_reviewed(text) from public, anon;
revoke execute on function public.refuse_banned_pesticide() from public, anon, authenticated;
-- المسجّلون يحتاجون دوال الملكية والمشرف لأن سياسات RLS تستدعيها، والدالتان الإداريتان تتحققان من is_admin داخلياً.
grant execute on function public.is_admin() to authenticated;
grant execute on function public.owns_farm(uuid) to authenticated;
grant execute on function public.owns_plot(uuid) to authenticated;
grant execute on function public.owns_schedule(uuid) to authenticated;
grant execute on function public.knowledge_status_counts() to authenticated;
grant execute on function public.publish_reviewed(text) to authenticated;
