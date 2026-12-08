# Supabase authentication diagnostics

Assumption for this repair: account registration remains handled by Supabase Auth from the browser, and public match data remains served by the Netlify function. This change only exposes the Supabase HTTP status/error code in the interface and classifies server-side connection failures. It does not change database schema, roles, permissions, or stored credentials. Logs must never include request bodies, email addresses, passwords, API keys, or bearer tokens.

