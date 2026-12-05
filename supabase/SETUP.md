# Supabase setup

1. In Authentication settings, turn off public sign-ups. Ensure the HRD Auth
   users exist and are linked to `public.karyawan.auth_user_id`. Existing
   `admin01` and `admin02` accounts do not need to be created by the migration;
   verify their employee profiles have `role = 'admin'`.
2. In the Supabase SQL Editor for project `ilorufctqhpklhonlooy`, run
   `migrations/20261203000000_attendance_rls.sql`. It creates or updates the
   database functions and RLS policies; it does not create Auth users or alter
   existing HRD account links. It can be rerun: table/column creation is guarded,
   policies are replaced, functions use `CREATE OR REPLACE`, and the sample
   shift is inserted only if it does not exist.
3. Add employee profiles in the app. For each profile, create an Auth user in
   the Supabase dashboard with the matching NIP email, then link it with this
   SQL in the SQL Editor:

   ```sql   
   UPDATE public.karyawan AS k
   SET auth_user_id = u.id
   FROM auth.users AS u
   WHERE k.nip = '1001'
     AND lower(u.email) = lower(k.nip || '@presensigps.invalid');
   ```

4. Log in using the NIP/username and that Auth user's password. The app converts
   a plain identifier to `<identifier>@presensigps.invalid`; for example,
   `admin01` uses `admin01@presensigps.invalid`. If an email is entered
   explicitly, the app sends it to Supabase Auth unchanged.

Only the public publishable key is used by Flutter. Never put a `service_role`
key in the app. The migration scopes attendance rows by the linked Auth user
and limits administrative access to profiles with `role = 'admin'`.
