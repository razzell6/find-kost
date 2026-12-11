-- 1. MEMBUAT TABEL PROFIL (Untuk data pengguna/mahasiswa/pekerja setelah login)
CREATE TABLE profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  nama_lengkap TEXT NOT NULL,
  nomor_hp VARCHAR(15),
  tipe_pengguna TEXT CHECK (tipe_pengguna IN ('pencari', 'pemilik')) DEFAULT 'pencari'
);

-- 2. MEMBUAT TABEL KOST (Untuk data rumah kost di daerah UNNES)
CREATE TABLE kosts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  nama_kost TEXT NOT NULL,
  alamat TEXT NOT NULL,
  area TEXT CHECK (area IN ('Sekaran', 'Banaran', 'Patemon', 'Ngijo')) NOT NULL,
  deskripsi TEXT,
  id_pemilik UUID REFERENCES profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 3. MEMBUAT TABEL KAMAR (Karena 1 kost bisa punya beberapa tipe kamar & harga)
CREATE TABLE rooms (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  id_kost UUID REFERENCES kosts(id) ON DELETE CASCADE,
  tipe_kamar TEXT NOT NULL, -- Contoh: 'Kamar Mandi Dalam', 'Kamar AC VIP'
  harga_per_bulan INTEGER NOT NULL,
  fasilitas TEXT[], -- Contoh pengisian nanti: {"Kasur", "WiFi", "Lemari"}
  tersedia BOOLEAN DEFAULT TRUE
);

-- ============================================================================
-- find-kost: Row Level Security untuk profiles, kosts, rooms
-- DRAF UNTUK DITINJAU. Belum dijalankan di project Supabase mana pun.
-- Letakkan setelah tiga CREATE TABLE di sql/skema_database.sql.
-- Aman dijalankan ulang (idempotent): policy lama dihapus dulu, lalu dibuat lagi.
--
-- Model akses
--   profiles : pengguna hanya bisa melihat, membuat, dan mengubah barisnya sendiri.
--              nomor_hp tidak terbaca publik.
--   kosts    : semua orang (termasuk anon) boleh membaca.
--              Hanya pengguna ber-tipe 'pemilik' yang boleh menambah kost atas namanya.
--              Hanya pemilik kost yang boleh mengubah atau menghapus kostnya.
--   rooms    : semua orang boleh membaca.
--              Tulis (insert/update/delete) hanya oleh pemilik kost induknya.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 1. Aktifkan RLS (juga di database baru yang tidak punya auto-RLS)
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.kosts    enable row level security;
alter table public.rooms    enable row level security;


-- ---------------------------------------------------------------------------
-- 2. Hak tabel (lapisan kedua di bawah RLS)
--    Supabase memberi anon dan authenticated hak penuh pada tabel baru.
--    Cabut yang tidak dipakai, sehingga RLS bukan satu-satunya penahan.
-- ---------------------------------------------------------------------------
revoke all    on public.profiles from anon;
revoke insert, update, delete on public.kosts from anon;
revoke insert, update, delete on public.rooms from anon;

-- Profil tidak pernah dihapus dari klien (hapus akun lewat auth.users, cascade).
revoke delete on public.profiles from authenticated;


-- ---------------------------------------------------------------------------
-- 3. PROFILES
--    (select auth.uid()) dibungkus subquery agar dievaluasi sekali per query,
--    bukan sekali per baris (saran performa dari dokumentasi Supabase).
-- ---------------------------------------------------------------------------
drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
  on public.profiles for select
  to authenticated
  using (id = (select auth.uid()));

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own"
  on public.profiles for insert
  to authenticated
  with check (id = (select auth.uid()));

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own"
  on public.profiles for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));


-- ---------------------------------------------------------------------------
-- 4. KOSTS
-- ---------------------------------------------------------------------------
-- Ganti policy bawaan dashboard yang bernama "Enable read access for all users".
drop policy if exists "Enable read access for all users" on public.kosts;

drop policy if exists "kosts_select_public" on public.kosts;
create policy "kosts_select_public"
  on public.kosts for select
  to anon, authenticated
  using (true);

drop policy if exists "kosts_insert_owner" on public.kosts;
create policy "kosts_insert_owner"
  on public.kosts for insert
  to authenticated
  with check (
    id_pemilik = (select auth.uid())
    and exists (
      select 1
      from public.profiles p
      where p.id = (select auth.uid())
        and p.tipe_pengguna = 'pemilik'
    )
  );

drop policy if exists "kosts_update_owner" on public.kosts;
create policy "kosts_update_owner"
  on public.kosts for update
  to authenticated
  using (id_pemilik = (select auth.uid()))
  with check (id_pemilik = (select auth.uid()));   -- mencegah memindahkan kepemilikan

drop policy if exists "kosts_delete_owner" on public.kosts;
create policy "kosts_delete_owner"
  on public.kosts for delete
  to authenticated
  using (id_pemilik = (select auth.uid()));


-- ---------------------------------------------------------------------------
-- 5. ROOMS (hak tulis mengikuti pemilik kost induk)
-- ---------------------------------------------------------------------------
drop policy if exists "rooms_select_public" on public.rooms;
create policy "rooms_select_public"
  on public.rooms for select
  to anon, authenticated
  using (true);

drop policy if exists "rooms_insert_owner" on public.rooms;
create policy "rooms_insert_owner"
  on public.rooms for insert
  to authenticated
  with check (
    exists (
      select 1 from public.kosts k
      where k.id = rooms.id_kost
        and k.id_pemilik = (select auth.uid())
    )
  );

drop policy if exists "rooms_update_owner" on public.rooms;
create policy "rooms_update_owner"
  on public.rooms for update
  to authenticated
  using (
    exists (
      select 1 from public.kosts k
      where k.id = rooms.id_kost
        and k.id_pemilik = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.kosts k
      where k.id = rooms.id_kost
        and k.id_pemilik = (select auth.uid())
    )
  );

drop policy if exists "rooms_delete_owner" on public.rooms;
create policy "rooms_delete_owner"
  on public.rooms for delete
  to authenticated
  using (
    exists (
      select 1 from public.kosts k
      where k.id = rooms.id_kost
        and k.id_pemilik = (select auth.uid())
    )
  );


-- ---------------------------------------------------------------------------
-- 6. Indeks untuk kolom yang dipakai policy
-- ---------------------------------------------------------------------------
create index if not exists kosts_id_pemilik_idx on public.kosts (id_pemilik);
create index if not exists rooms_id_kost_idx    on public.rooms (id_kost);


-- ---------------------------------------------------------------------------
-- 7. OPSIONAL (nonaktif): buat baris profiles otomatis saat pendaftaran
--
-- Kode klien saat ini (AuthContext.signUp) hanya memanggil supabase.auth.signUp
-- dan tidak membuat baris profiles. Tanpa baris profiles, policy kosts_insert_owner
-- tidak pernah terpenuhi, jadi pemilik belum bisa menambah kost.
-- Bila konfirmasi email aktif, pengguna belum punya sesi tepat setelah signUp,
-- sehingga INSERT dari klien ke profiles akan ditolak RLS. Trigger di bawah
-- menghindari masalah itu. Klien mengirim data lewat:
--   supabase.auth.signUp({ email, password,
--     options: { data: { nama_lengkap: '...', nomor_hp: '...', tipe_pengguna: 'pemilik' } } })
-- Hapus tanda komentar bila Anda memilih jalur ini.
-- ---------------------------------------------------------------------------
-- create or replace function public.handle_new_user()
-- returns trigger
-- language plpgsql
-- security definer
-- set search_path = ''
-- as $$
-- begin
--   insert into public.profiles (id, nama_lengkap, nomor_hp, tipe_pengguna)
--   values (
--     new.id,
--     coalesce(nullif(new.raw_user_meta_data ->> 'nama_lengkap', ''), split_part(new.email, '@', 1)),
--     left(new.raw_user_meta_data ->> 'nomor_hp', 15),
--     case when new.raw_user_meta_data ->> 'tipe_pengguna' = 'pemilik'
--          then 'pemilik' else 'pencari' end
--   );
--   return new;
-- end;
-- $$;
--
-- revoke execute on function public.handle_new_user() from public, anon, authenticated;
--
-- drop trigger if exists on_auth_user_created on auth.users;
-- create trigger on_auth_user_created
--   after insert on auth.users
--   for each row execute function public.handle_new_user();


-- ---------------------------------------------------------------------------
-- 8. OPSIONAL (nonaktif): tampilkan kontak pemilik ke publik tanpa membuka profiles
--    Policy di atas menyembunyikan nomor_hp. Bila halaman detail kost perlu
--    menampilkan nama pemilik, pakai view yang hanya memuat kolom yang aman.
--    Jangan sertakan nomor_hp kecuali pemilik setuju nomornya tampil ke semua orang.
-- ---------------------------------------------------------------------------
-- create or replace view public.pemilik_publik as
--   select p.id, p.nama_lengkap
--   from public.profiles p
--   where p.tipe_pengguna = 'pemilik';
-- grant select on public.pemilik_publik to anon, authenticated;
-- Catatan: view ini TIDAK saya uji. Ia berjalan dengan hak pembuatnya dan melewati RLS
-- profiles (itu sebabnya kolomnya dibatasi). Advisor Supabase biasanya menandai view
-- seperti ini (security_definer_view). Alternatif yang lebih bersih: simpan nama pemilik
-- di kolom kosts (mis. nama_pemilik) saat kost dibuat, lalu hapus kebutuhan view ini.


-- ---------------------------------------------------------------------------
-- 9. Uji manual di SQL Editor (jalankan satu per satu, ganti UUID)
-- ---------------------------------------------------------------------------
-- Tiru pengguna login:
--   set local role authenticated;
--   select set_config('request.jwt.claim.sub', '<uuid-pengguna>', true);
-- Tiru pengunjung anonim:
--   set local role anon;
--
-- Harus berhasil: select * from kosts;                       (anon dan authenticated)
-- Harus 0 baris : select * from profiles;                    (anon: error izin; pengguna lain: 0 baris)
-- Harus gagal   : insert into kosts (...) sebagai 'pencari'   (new row violates row-level security)
-- Harus gagal   : update kosts set nama_kost='x' sebagai bukan pemilik  (0 baris terpengaruh)
-- Harus gagal   : insert into rooms (...) untuk kost milik orang lain