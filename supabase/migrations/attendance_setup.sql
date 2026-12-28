CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

CREATE TABLE IF NOT EXISTS public.karyawan (
  nip varchar(20) PRIMARY KEY,
  auth_user_id uuid UNIQUE REFERENCES auth.users(id) ON DELETE SET NULL,
  nama_lengkap varchar(120) NOT NULL,
  divisi varchar(80) NOT NULL,
  jabatan varchar(80) NOT NULL,
  tipe_karyawan varchar(20) NOT NULL DEFAULT 'Tetap'
    CHECK (tipe_karyawan IN ('Tetap', 'Kontrak')),
  role varchar(20) NOT NULL DEFAULT 'karyawan'
    CHECK (role IN ('karyawan', 'admin')),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.karyawan
  ADD COLUMN IF NOT EXISTS auth_user_id uuid
  REFERENCES auth.users(id) ON DELETE SET NULL;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint AS c
    JOIN pg_attribute AS a
      ON a.attrelid = c.conrelid
     AND a.attnum = ANY(c.conkey)
    WHERE c.conrelid = 'public.karyawan'::regclass
      AND c.contype = 'f'
      AND c.confrelid = 'auth.users'::regclass
      AND a.attname = 'auth_user_id'
  ) THEN
    ALTER TABLE public.karyawan
      ADD CONSTRAINT karyawan_auth_user_id_fkey
      FOREIGN KEY (auth_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
  END IF;
END
$$;

CREATE TABLE IF NOT EXISTS public.jadwal_kerja_shift (
  id varchar(20) PRIMARY KEY,
  nama_kegiatan varchar(150) NOT NULL,
  kategori varchar(50) NOT NULL,
  lokasi varchar(200) NOT NULL,
  tanggal date NOT NULL,
  jam_mulai time NOT NULL,
  jam_selesai time NOT NULL,
  latitude double precision NOT NULL CHECK (latitude BETWEEN -90 AND 90),
  longitude double precision NOT NULL CHECK (longitude BETWEEN -180 AND 180),
  radius_meter double precision NOT NULL DEFAULT 50
    CHECK (radius_meter BETWEEN 10 AND 500),
  kode_qr_basis varchar(30) NOT NULL,
  sesi_dibuka boolean NOT NULL DEFAULT true,
  spot_check_aktif boolean NOT NULL DEFAULT false,
  topik_voting varchar(255) NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (jam_selesai > jam_mulai)
);

CREATE TABLE IF NOT EXISTS public.laporan_presensi (
  id_laporan varchar(30) PRIMARY KEY,
  id_jadwal varchar(20) NOT NULL
    REFERENCES public.jadwal_kerja_shift(id) ON DELETE CASCADE,
  nip varchar(20) NOT NULL
    REFERENCES public.karyawan(nip) ON DELETE CASCADE,
  jenis varchar(20) NOT NULL DEFAULT 'hadir'
    CHECK (jenis IN ('hadir', 'izin', 'sakit')),
  status_verifikasi varchar(20) NOT NULL DEFAULT 'terverifikasi'
    CHECK (status_verifikasi IN ('terverifikasi', 'menungguAdmin', 'ditolak')),
  metode varchar(60) NOT NULL,
  waktu_masuk timestamptz NOT NULL DEFAULT now(),
  waktu_keluar timestamptz,
  latitude_user double precision NOT NULL CHECK (latitude_user BETWEEN -90 AND 90),
  longitude_user double precision NOT NULL CHECK (longitude_user BETWEEN -180 AND 180),
  jarak_meter double precision NOT NULL DEFAULT 0,
  batas_radius_meter double precision NOT NULL DEFAULT 50,
  catatan text NOT NULL DEFAULT '',
  kode_verifikasi varchar(20) NOT NULL UNIQUE,
  laporan_kinerja text,
  pilihan_voting varchar(20) CHECK (pilihan_voting IN ('Setuju', 'Revisi')),
  lolos_spot_check boolean NOT NULL DEFAULT false,
  ada_anomali_gps boolean NOT NULL DEFAULT false,
  poin_disiplin integer NOT NULL DEFAULT 10,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (nip, id_jadwal)
);

CREATE TABLE IF NOT EXISTS public.live_locations (
  id_laporan varchar(30) PRIMARY KEY
    REFERENCES public.laporan_presensi(id_laporan) ON DELETE CASCADE,
  nip varchar(20) NOT NULL
    REFERENCES public.karyawan(nip) ON DELETE CASCADE,
  active boolean NOT NULL DEFAULT false,
  consented_at timestamptz NOT NULL DEFAULT now(),
  latitude double precision CHECK (latitude BETWEEN -90 AND 90),
  longitude double precision CHECK (longitude BETWEEN -180 AND 180),
  accuracy_m double precision CHECK (accuracy_m >= 0),
  updated_at timestamptz
);

CREATE SEQUENCE IF NOT EXISTS public.jadwal_shift_id_seq START WITH 1;

CREATE OR REPLACE FUNCTION public.current_nip()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT k.nip
  FROM public.karyawan AS k
  WHERE k.auth_user_id = auth.uid()
  LIMIT 1
$$;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.karyawan AS k
    WHERE k.auth_user_id = auth.uid()
      AND k.role = 'admin'
  )
$$;

CREATE OR REPLACE FUNCTION public.hitung_jarak_meter(
  lat1 double precision,
  lon1 double precision,
  lat2 double precision,
  lon2 double precision
)
RETURNS double precision
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT 6371000.0 * 2 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2)
    + cos(radians(lat1)) * cos(radians(lat2))
      * power(sin(radians(lon2 - lon1) / 2), 2)
  ))
$$;

CREATE OR REPLACE FUNCTION public.fnv1a_32(value text)
RETURNS bigint
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  result bigint := 2166136261;
  i integer;
BEGIN
  FOR i IN 1..char_length(value) LOOP
    result := ((result # ascii(substr(value, i, 1))) * 16777619) % 4294967296;
  END LOOP;
  RETURN result;
END
$$;

CREATE OR REPLACE FUNCTION public.rolling_qr(kode_basis text, at_time timestamptz DEFAULT now())
RETURNS text
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT kode_basis || '-' || lpad((
    public.fnv1a_32(
      kode_basis || '|' ||
      floor(extract(epoch FROM at_time) * 1000 / 30000)::bigint::text
    ) % 10000
  )::text, 4, '0')
$$;

CREATE OR REPLACE FUNCTION public.hitung_poin(
  p_status text,
  p_jenis text,
  p_spot_check boolean,
  p_waktu_keluar timestamptz,
  p_laporan_kinerja text,
  p_anomali boolean
)
RETURNS integer
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE
    WHEN p_status = 'ditolak' THEN 0
    WHEN p_jenis <> 'hadir' THEN 2
    ELSE 10
      + CASE WHEN p_spot_check THEN 5 ELSE 0 END
      + CASE WHEN p_waktu_keluar IS NOT NULL AND coalesce(p_laporan_kinerja, '') <> '' THEN 5 ELSE 0 END
      - CASE WHEN p_anomali THEN 5 ELSE 0 END
  END
$$;

CREATE OR REPLACE FUNCTION public.create_jadwal(
  p_nama_kegiatan text,
  p_kategori text,
  p_lokasi text,
  p_tanggal date,
  p_jam_mulai time,
  p_jam_selesai time,
  p_latitude double precision,
  p_longitude double precision,
  p_radius_meter double precision,
  p_topik_voting text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  new_id text;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses khusus HRD/Admin.';
  END IF;
  IF p_tanggal < current_date OR p_jam_selesai <= p_jam_mulai THEN
    RAISE EXCEPTION 'Tanggal atau rentang waktu jadwal tidak valid.';
  END IF;

  new_id := 'SHF-' || lpad(nextval('public.jadwal_shift_id_seq')::text, 2, '0');
  INSERT INTO public.jadwal_kerja_shift (
    id, nama_kegiatan, kategori, lokasi, tanggal, jam_mulai, jam_selesai,
    latitude, longitude, radius_meter, kode_qr_basis, topik_voting
  ) VALUES (
    new_id, trim(p_nama_kegiatan), trim(p_kategori), trim(p_lokasi),
    p_tanggal, p_jam_mulai, p_jam_selesai, p_latitude, p_longitude,
    p_radius_meter, 'QR-' || new_id, trim(p_topik_voting)
  );
  RETURN jsonb_build_object('id', new_id);
END
$$;

CREATE OR REPLACE FUNCTION public.presensi_masuk(
  p_id_jadwal text,
  p_metode text,
  p_latitude double precision,
  p_longitude double precision,
  p_token_qr text DEFAULT NULL,
  p_kecepatan_mps double precision DEFAULT 0.8
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  employee_nip text := public.current_nip();
  shift public.jadwal_kerja_shift%ROWTYPE;
  distance_m double precision;
  report_id text;
  verification_code text;
BEGIN
  IF employee_nip IS NULL THEN
    RAISE EXCEPTION 'Profil karyawan belum terhubung ke akun.';
  END IF;
  SELECT * INTO shift
  FROM public.jadwal_kerja_shift
  WHERE id = p_id_jadwal AND sesi_dibuka;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Jadwal tidak ditemukan atau sesi ditutup.';
  END IF;
  IF p_kecepatan_mps > 35 THEN
    RAISE EXCEPTION 'Anomali koordinat terdeteksi.';
  END IF;
  distance_m := public.hitung_jarak_meter(
    shift.latitude, shift.longitude, p_latitude, p_longitude
  );
  IF distance_m > shift.radius_meter THEN
    RAISE EXCEPTION 'Di luar radius kantor (% m).', round(distance_m::numeric, 1);
  END IF;
  IF position('QR' IN upper(p_metode)) > 0
     AND coalesce(trim(p_token_qr), '') <> public.rolling_qr(shift.kode_qr_basis) THEN
    RAISE EXCEPTION 'Token Rolling QR kedaluwarsa atau salah.';
  END IF;

  report_id := 'LP-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
  verification_code := 'VER-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
  INSERT INTO public.laporan_presensi (
    id_laporan, id_jadwal, nip, jenis, status_verifikasi, metode,
    waktu_masuk, latitude_user, longitude_user, jarak_meter,
    batas_radius_meter, catatan, kode_verifikasi, poin_disiplin
  ) VALUES (
    report_id, shift.id, employee_nip, 'hadir', 'terverifikasi', p_metode,
    now(), p_latitude, p_longitude, round(distance_m::numeric, 2),
    shift.radius_meter,
    format(
      'Dalam radius (%s m / Maks %s m)',
      round(distance_m::numeric, 1),
      shift.radius_meter::integer
    ),
    verification_code, 10
  );
  RETURN jsonb_build_object(
    'id_laporan', report_id,
    'kode_verifikasi', verification_code,
    'poin', 10
  );
END
$$;

CREATE OR REPLACE FUNCTION public.konfirmasi_spot_check(
  p_id_laporan text,
  p_latitude double precision,
  p_longitude double precision,
  p_kecepatan_mps double precision DEFAULT 0.8
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  report public.laporan_presensi%ROWTYPE;
  shift public.jadwal_kerja_shift%ROWTYPE;
  distance_m double precision;
BEGIN
  SELECT * INTO report
  FROM public.laporan_presensi
  WHERE id_laporan = p_id_laporan AND nip = public.current_nip()
    AND jenis = 'hadir' AND waktu_keluar IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Presensi aktif tidak ditemukan.';
  END IF;
  SELECT * INTO shift FROM public.jadwal_kerja_shift WHERE id = report.id_jadwal;
  IF p_kecepatan_mps > 35 THEN
    RAISE EXCEPTION 'Gagal: anomali lokasi terdeteksi.';
  END IF;
  distance_m := public.hitung_jarak_meter(
    shift.latitude, shift.longitude, p_latitude, p_longitude
  );
  IF distance_m > shift.radius_meter THEN
    RAISE EXCEPTION 'Di luar radius kantor (% m).', round(distance_m::numeric, 1);
  END IF;
  UPDATE public.laporan_presensi
  SET lolos_spot_check = true,
      poin_disiplin = public.hitung_poin(
        status_verifikasi, jenis, true, waktu_keluar, laporan_kinerja, ada_anomali_gps
      )
  WHERE id_laporan = p_id_laporan;
  RETURN jsonb_build_object('message', 'Uji Petik terverifikasi.', 'poin', (SELECT poin_disiplin FROM public.laporan_presensi WHERE id_laporan = p_id_laporan));
END
$$;

CREATE OR REPLACE FUNCTION public.check_out_presensi(
  p_id_laporan text,
  p_latitude double precision,
  p_longitude double precision,
  p_laporan_kinerja text,
  p_pilihan_voting text,
  p_kecepatan_mps double precision DEFAULT 0.8
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  report public.laporan_presensi%ROWTYPE;
  shift public.jadwal_kerja_shift%ROWTYPE;
  distance_m double precision;
  checkout_time timestamptz := now();
  new_points integer;
BEGIN
  SELECT * INTO report
  FROM public.laporan_presensi
  WHERE id_laporan = p_id_laporan AND nip = public.current_nip()
    AND jenis = 'hadir' AND waktu_keluar IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Presensi aktif tidak ditemukan.';
  END IF;
  IF length(trim(coalesce(p_laporan_kinerja, ''))) < 10
     OR p_pilihan_voting NOT IN ('Setuju', 'Revisi') THEN
    RAISE EXCEPTION 'Laporan kinerja dan pilihan voting wajib diisi.';
  END IF;
  IF p_kecepatan_mps > 35 THEN
    RAISE EXCEPTION 'Anomali lokasi masih aktif.';
  END IF;
  SELECT * INTO shift FROM public.jadwal_kerja_shift WHERE id = report.id_jadwal;
  distance_m := public.hitung_jarak_meter(
    shift.latitude, shift.longitude, p_latitude, p_longitude
  );
  IF distance_m > shift.radius_meter THEN
    RAISE EXCEPTION 'Di luar radius kantor (% m).', round(distance_m::numeric, 1);
  END IF;
  new_points := public.hitung_poin(
    report.status_verifikasi, report.jenis, report.lolos_spot_check,
    checkout_time, trim(p_laporan_kinerja), report.ada_anomali_gps
  );
  UPDATE public.laporan_presensi
  SET waktu_keluar = checkout_time,
      laporan_kinerja = trim(p_laporan_kinerja),
      pilihan_voting = p_pilihan_voting,
      poin_disiplin = new_points
  WHERE id_laporan = p_id_laporan;
  UPDATE public.live_locations
  SET active = false, latitude = NULL, longitude = NULL, accuracy_m = NULL,
      updated_at = checkout_time
  WHERE id_laporan = p_id_laporan;
  RETURN jsonb_build_object('message', 'Check-out tersimpan.', 'poin', new_points);
END
$$;

CREATE OR REPLACE FUNCTION public.ajukan_izin(
  p_id_jadwal text,
  p_jenis text,
  p_alasan text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  employee_nip text := public.current_nip();
  shift public.jadwal_kerja_shift%ROWTYPE;
  report_id text := 'IZN-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
  verification_code text := 'VER-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
BEGIN
  IF employee_nip IS NULL OR p_jenis NOT IN ('izin', 'sakit')
     OR length(trim(coalesce(p_alasan, ''))) < 5 THEN
    RAISE EXCEPTION 'Pengajuan izin tidak valid.';
  END IF;
  SELECT * INTO shift
  FROM public.jadwal_kerja_shift
  WHERE id = p_id_jadwal AND sesi_dibuka;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Sesi sudah ditutup.';
  END IF;
  INSERT INTO public.laporan_presensi (
    id_laporan, id_jadwal, nip, jenis, status_verifikasi, metode,
    waktu_masuk, latitude_user, longitude_user, jarak_meter,
    batas_radius_meter, catatan, kode_verifikasi, poin_disiplin
  ) VALUES (
    report_id, shift.id, employee_nip, p_jenis, 'menungguAdmin',
    CASE WHEN p_jenis = 'sakit' THEN 'Pengajuan Sakit' ELSE 'Pengajuan Izin' END,
    now(), shift.latitude, shift.longitude, 0, shift.radius_meter,
    trim(p_alasan), verification_code, 2
  );
  RETURN jsonb_build_object('id_laporan', report_id, 'kode_verifikasi', verification_code);
END
$$;

CREATE OR REPLACE FUNCTION public.verifikasi_izin(
  p_id_laporan text,
  p_status_baru text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  report public.laporan_presensi%ROWTYPE;
  new_points integer;
BEGIN
  IF NOT public.is_admin() OR p_status_baru NOT IN ('terverifikasi', 'ditolak') THEN
    RAISE EXCEPTION 'Akses atau status verifikasi tidak valid.';
  END IF;
  SELECT * INTO report
  FROM public.laporan_presensi
  WHERE id_laporan = p_id_laporan AND jenis IN ('izin', 'sakit');
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Pengajuan tidak ditemukan.';
  END IF;
  new_points := public.hitung_poin(
    p_status_baru, report.jenis, report.lolos_spot_check,
    report.waktu_keluar, report.laporan_kinerja, report.ada_anomali_gps
  );
  UPDATE public.laporan_presensi
  SET status_verifikasi = p_status_baru, poin_disiplin = new_points
  WHERE id_laporan = p_id_laporan;
  RETURN jsonb_build_object('id_laporan', p_id_laporan, 'status_verifikasi', p_status_baru, 'poin', new_points);
END
$$;

CREATE OR REPLACE FUNCTION public.start_live_location(
  p_id_laporan text,
  p_consent boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  employee_nip text := public.current_nip();
  consent_time timestamptz := now();
BEGIN
  IF employee_nip IS NULL OR NOT coalesce(p_consent, false) THEN
    RAISE EXCEPTION 'Persetujuan dan sesi karyawan diperlukan.';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.laporan_presensi
    WHERE id_laporan = p_id_laporan AND nip = employee_nip
      AND jenis = 'hadir' AND waktu_keluar IS NULL
  ) THEN
    RAISE EXCEPTION 'Presensi aktif tidak ditemukan atau sudah check-out.';
  END IF;
  UPDATE public.live_locations
  SET active = false, latitude = NULL, longitude = NULL, accuracy_m = NULL,
      updated_at = consent_time
  WHERE nip = employee_nip AND active;
  INSERT INTO public.live_locations (
    id_laporan, nip, active, consented_at, latitude, longitude, accuracy_m, updated_at
  ) VALUES (
    p_id_laporan, employee_nip, true, consent_time, NULL, NULL, NULL, NULL
  )
  ON CONFLICT (id_laporan) DO UPDATE
  SET active = true, consented_at = EXCLUDED.consented_at,
      latitude = NULL, longitude = NULL, accuracy_m = NULL, updated_at = NULL
  WHERE public.live_locations.nip = employee_nip;
  RETURN jsonb_build_object('id_laporan', p_id_laporan, 'consented_at', consent_time);
END
$$;

CREATE OR REPLACE FUNCTION public.update_live_location(
  p_id_laporan text,
  p_latitude double precision,
  p_longitude double precision,
  p_accuracy_m double precision
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  employee_nip text := public.current_nip();
  update_time timestamptz := now();
BEGIN
  IF employee_nip IS NULL
     OR p_latitude NOT BETWEEN -90 AND 90
     OR p_longitude NOT BETWEEN -180 AND 180
     OR p_accuracy_m NOT BETWEEN 0 AND 10000 THEN
    RAISE EXCEPTION 'Koordinat live GPS tidak valid.';
  END IF;
  UPDATE public.live_locations AS location
  SET latitude = p_latitude, longitude = p_longitude, accuracy_m = p_accuracy_m,
      updated_at = update_time
  WHERE location.id_laporan = p_id_laporan AND location.nip = employee_nip
    AND location.active
    AND EXISTS (
      SELECT 1 FROM public.laporan_presensi AS report
      WHERE report.id_laporan = location.id_laporan
        AND report.waktu_keluar IS NULL
    );
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Berbagi lokasi belum aktif atau presensi sudah berakhir.';
  END IF;
  RETURN jsonb_build_object('updated_at', update_time);
END
$$;

CREATE OR REPLACE FUNCTION public.stop_live_location(p_id_laporan text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
BEGIN
  UPDATE public.live_locations
  SET active = false, latitude = NULL, longitude = NULL, accuracy_m = NULL,
      updated_at = now()
  WHERE id_laporan = p_id_laporan
    AND nip = public.current_nip()
    AND active;
  RETURN jsonb_build_object('message', 'Berbagi lokasi dihentikan.');
END
$$;

CREATE OR REPLACE FUNCTION public.get_live_locations()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  result jsonb;
  cutoff timestamptz := now() - interval '60 seconds';
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Akses khusus HRD/Admin.';
  END IF;
  UPDATE public.live_locations
  SET active = false, latitude = NULL, longitude = NULL, accuracy_m = NULL,
      updated_at = now()
  WHERE active AND (updated_at IS NULL OR updated_at < cutoff);
  SELECT coalesce(jsonb_agg(jsonb_build_object(
    'id_laporan', l.id_laporan,
    'nip', l.nip,
    'nama_karyawan', k.nama_lengkap,
    'divisi', k.divisi,
    'latitude', l.latitude,
    'longitude', l.longitude,
    'accuracy_m', l.accuracy_m,
    'updated_at', l.updated_at
  )), '[]'::jsonb)
  INTO result
  FROM public.live_locations AS l
  JOIN public.karyawan AS k ON k.nip = l.nip
  JOIN public.laporan_presensi AS r ON r.id_laporan = l.id_laporan
  WHERE l.active AND l.updated_at >= cutoff
    AND l.latitude IS NOT NULL AND r.waktu_keluar IS NULL;
  RETURN result;
END
$$;

ALTER TABLE public.karyawan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jadwal_kerja_shift ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.laporan_presensi ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.live_locations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS karyawan_read_self_or_admin ON public.karyawan;
CREATE POLICY karyawan_read_self_or_admin ON public.karyawan
FOR SELECT TO authenticated
USING (auth_user_id = auth.uid() OR public.is_admin());
DROP POLICY IF EXISTS karyawan_admin_write ON public.karyawan;
CREATE POLICY karyawan_admin_write ON public.karyawan
FOR ALL TO authenticated
USING (public.is_admin())
WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS jadwal_authenticated_read ON public.jadwal_kerja_shift;
CREATE POLICY jadwal_authenticated_read ON public.jadwal_kerja_shift
FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS jadwal_admin_write ON public.jadwal_kerja_shift;
CREATE POLICY jadwal_admin_write ON public.jadwal_kerja_shift
FOR ALL TO authenticated
USING (public.is_admin())
WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS laporan_read_self_or_admin ON public.laporan_presensi;
CREATE POLICY laporan_read_self_or_admin ON public.laporan_presensi
FOR SELECT TO authenticated
USING (nip = public.current_nip() OR public.is_admin());
DROP POLICY IF EXISTS laporan_admin_delete ON public.laporan_presensi;
CREATE POLICY laporan_admin_delete ON public.laporan_presensi
FOR DELETE TO authenticated USING (public.is_admin());

DROP POLICY IF EXISTS live_location_read_self_or_admin ON public.live_locations;
CREATE POLICY live_location_read_self_or_admin ON public.live_locations
FOR SELECT TO authenticated
USING (nip = public.current_nip() OR public.is_admin());

REVOKE ALL ON public.karyawan, public.jadwal_kerja_shift,
  public.laporan_presensi, public.live_locations FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.karyawan TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.jadwal_kerja_shift TO authenticated;
GRANT SELECT, DELETE ON public.laporan_presensi TO authenticated;
GRANT SELECT ON public.live_locations TO authenticated;
GRANT USAGE, SELECT ON SEQUENCE public.jadwal_shift_id_seq TO authenticated;

REVOKE ALL ON FUNCTION public.current_nip() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.current_nip() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;

REVOKE ALL ON FUNCTION public.create_jadwal(text,text,text,date,time,time,double precision,double precision,double precision,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.presensi_masuk(text,text,double precision,double precision,text,double precision) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.konfirmasi_spot_check(text,double precision,double precision,double precision) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.check_out_presensi(text,double precision,double precision,text,text,double precision) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.ajukan_izin(text,text,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.verifikasi_izin(text,text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.start_live_location(text,boolean) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.update_live_location(text,double precision,double precision,double precision) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.stop_live_location(text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_live_locations() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_jadwal(text,text,text,date,time,time,double precision,double precision,double precision,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.presensi_masuk(text,text,double precision,double precision,text,double precision) TO authenticated;
GRANT EXECUTE ON FUNCTION public.konfirmasi_spot_check(text,double precision,double precision,double precision) TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_out_presensi(text,double precision,double precision,text,text,double precision) TO authenticated;
GRANT EXECUTE ON FUNCTION public.ajukan_izin(text,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.verifikasi_izin(text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.start_live_location(text,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_live_location(text,double precision,double precision,double precision) TO authenticated;
GRANT EXECUTE ON FUNCTION public.stop_live_location(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_live_locations() TO authenticated;

INSERT INTO public.jadwal_kerja_shift (
  id, nama_kegiatan, kategori, lokasi, tanggal, jam_mulai, jam_selesai,
  latitude, longitude, radius_meter, kode_qr_basis, sesi_dibuka,
  spot_check_aktif, topik_voting
) VALUES (
  'SHF-01', 'Shift Kantor', 'Shift Kantor', 'Kantor Pusat',
  current_date, time '08:00', time '17:00', -6.229728, 106.829540,
  50, 'QR-SHF-01', true, false, 'Setuju Evaluasi Operasional Hari Ini?'
)
ON CONFLICT (id) DO NOTHING;
