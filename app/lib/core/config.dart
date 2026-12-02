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
