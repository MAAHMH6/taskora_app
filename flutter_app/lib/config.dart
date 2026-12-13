// Supabase project configuration.
// The anon key is a public client key (protected by Row Level Security),
// the same value the web build ships in VITE_SUPABASE_ANON_KEY.
// Override at build time with:
//   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
const String supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://bxjcpbzwlcwauyutvddc.supabase.co',
);

const String supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue:
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ4amNwYnp3bGN3YXV5dXR2ZGRjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYyMzMxMDIsImV4cCI6MjExMTgwOTEwMn0.Gf2KQm36ytsjgIFxNZWs-KA4QDdruiKzY5nZcgSP6PI',
);
