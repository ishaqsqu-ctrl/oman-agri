import 'package:flutter_riverpod/flutter_riverpod.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// MapTiler client key for satellite imagery (restricted to the app's domains
/// in the MapTiler dashboard). Empty: the free OpenFreeMap street map.
const mapTilerKey = String.fromEnvironment('MAPTILER_KEY');
const showDrafts = bool.fromEnvironment('SHOW_DRAFTS');

bool get hasBackend => supabaseUrl.isNotEmpty;

/// Injectable so tests can simulate builds with and without a backend.
final hasBackendProvider = Provider<bool>((ref) => hasBackend);

/// Sign-in with an Omani phone number and an SMS code (PLAN 1.1). Off until
/// the owner chooses an SMS provider and it is set in Supabase
/// (docs/requests/04_sms_provider.md); then build with PHONE_AUTH=true.
const phoneAuth = bool.fromEnvironment('PHONE_AUTH');
final phoneAuthProvider = Provider<bool>((ref) => phoneAuth);

/// Public support address shown in the privacy policy (set at build time with
/// --dart-define=SUPPORT_EMAIL=...). Empty hides the contact line.
const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');
