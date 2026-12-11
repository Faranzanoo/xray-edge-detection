#!/usr/bin/env bash
# Pemeriksaan keamanan otomatis sebelum commit / push.
# Dijalankan otomatis oleh hook git (lihat scripts/hooks), atau manual dari root repo:
#   bash scripts/prepush_check.sh
# Aman dipakai sebelum maupun sesudah 'git add' / 'git commit'.
set -u

# --- SESUAIKAN ---------------------------------------------------------------
# Kata yang TIDAK boleh muncul di repo (nama kampus, NIM, nama dosen, dst).
# Pisahkan dengan tanda "|", huruf besar/kecil tidak dibedakan.
# Contoh: EXTRA_PATTERNS="universitas contoh|12345678|nama dosen"
EXTRA_PATTERNS=""
# Email commit wajib berakhiran ini (email privat GitHub):
NOREPLY_REGEX='@users\.noreply\.github\.com$'
# Di RIWAYAT commit, dua jenis email lain juga sah: committer bawaan GitHub saat Anda
# mengedit lewat situs web (noreply@github.com) dan email bot seperti Dependabot (sudah cocok pola di atas).
HISTORY_OK_REGEX='@users\.noreply\.github\.com$|^noreply@github\.com$'
# -----------------------------------------------------------------------------

fail=0
warn=0
ok()       { echo "  [OK]      $*"; }
say_fail() { echo "  [GAGAL]   $*"; fail=1; }
say_warn() { echo "  [PERIKSA] $*"; warn=1; }
indent()   { sed 's/^/             /'; }

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "Bukan repo git. Jalankan 'git init' dulu."; exit 1; }
cd "$(git rev-parse --show-toplevel)" || exit 1
has_commit=0
git rev-parse --verify -q HEAD >/dev/null 2>&1 && has_commit=1

# Kata kunci (tidak peka huruf besar/kecil)
KW_PATTERN="gmail|yahoo|hotmail|outlook\.com|passw(or)?d|secret|api[_-]?key|token|bearer |private[_ ]key|\bnim\b"
[ -n "$EXTRA_PATTERNS" ] && KW_PATTERN="$KW_PATTERN|$EXTRA_PATTERNS"
# Format kunci/kredensial yang dikenal (peka huruf besar/kecil)
KEY_PATTERN='gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|(AKIA|ASIA)[0-9A-Z]{16}|\bsk-[A-Za-z0-9_-]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}|AIza[0-9A-Za-z_-]{30,}|glpat-[A-Za-z0-9_-]{20,}|\bhf_[A-Za-z0-9]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|eyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{10,}|(postgres(ql)?|mysql|mongodb(\+srv)?|redis|amqps?)://[^ :/@]+:[^ @]+@|https?://[^/ :@]+:[^/ @]+@'
# Berkas yang tidak boleh ikut (kecuali .env.example)
FORBIDDEN='\.(zip|log|pem|key|p12|pfx|jks|keystore|kdbx|ovpn|dcm|sqlite3?|db|tfstate|tfvars)$|(^|/)\.env(\.|$)|(^|/)\.(npmrc|pypirc|netrc|htpasswd)$|(^|/)id_(rsa|ed25519|ecdsa|dsa)|(^|/)(credentials|secrets?|service[-_]account|client[-_]secret)[^/]*\.(json|ya?ml|txt|ini)$|(^|/)\.(aws|ssh|gnupg)/|^(images|hasil_xray_edges|results)/|^data/(real|raw)/'
SELF=':!scripts/prepush_check.sh'
KW_EXCLUDES=("$SELF" ':!.gitignore' ':!.env.example')   # .gitignore & .env.example memang memuat nama-nama ini

echo "== 1. Identitas git dan hook =="
name=$(git config user.name || true)
email=$(git config user.email || true)
if [ -n "$name" ]; then ok "user.name  = $name"; else say_fail "user.name belum diatur"; fi
if [ -z "$email" ]; then
  say_fail "user.email belum diatur"
elif echo "$email" | grep -Eq "$NOREPLY_REGEX"; then
  ok "user.email = $email"
else
  say_fail "user.email ($email) BUKAN email noreply GitHub"
fi
if [ "$has_commit" -eq 1 ]; then
  bad_mail=$(git log --all --format='%ae%n%ce' | sort -u | grep -v '^$' | grep -Ev "$HISTORY_OK_REGEX" || true)
  if [ -n "$bad_mail" ]; then say_fail "ada commit dengan email non-noreply:"; echo "$bad_mail" | indent
  else ok "semua commit memakai email noreply (termasuk committer GitHub / bot)"; fi
fi
if [ "$(git config core.hooksPath || true)" = "scripts/hooks" ]; then
  ok "hook otomatis aktif (core.hooksPath = scripts/hooks)"
else
  say_warn "hook otomatis BELUM aktif. Aktifkan sekali:  git config core.hooksPath scripts/hooks"
fi

echo; echo "== 2. File yang akan ikut =="
files=$(git ls-files -co --exclude-standard)
echo "$files" | sed 's/^/  /'

echo; echo "== 3. File terlarang (env/kunci/kredensial/data nyata/hasil olahan) =="
bad=$(echo "$files" | grep -Ei "$FORBIDDEN" | grep -Evi '\.env\.example$' || true)
if [ -n "$bad" ]; then say_fail "file ini tidak boleh ikut:"; echo "$bad" | indent; else ok "tidak ada file terlarang"; fi
ign_ok=1
for p in .env .env.local .env.production server.pem private.key my.kdbx credentials.json service-account.json \
         client_secret_1.json secrets.yml .npmrc .pypirc .netrc terraform.tfstate prod.tfvars \
         .aws/credentials .ssh/id_rsa id_rsa data/real/a.png results/a.png sample.dcm backup.zip app.log; do
  git check-ignore -q "$p" || { say_fail "'$p' TIDAK diabaikan oleh .gitignore"; ign_ok=0; }
done
git check-ignore -q .env.example && { say_fail ".env.example seharusnya BOLEH ikut (hapus pola yang memblokirnya)"; ign_ok=0; }
[ "$ign_ok" -eq 1 ] && ok ".gitignore memblokir 23 jenis file rahasia/data nyata dan mengizinkan .env.example"
if [ "$has_commit" -eq 1 ]; then
  hist_bad=$(git log --all --name-only --format='' | sort -u | grep -Ei "$FORBIDDEN" | grep -Evi '\.env\.example$' || true)
  if [ -n "$hist_bad" ]; then say_fail "file terlarang pernah masuk riwayat commit:"; echo "$hist_bad" | indent; fi
fi

echo; echo "== 4. Pola sensitif (kata kunci, format kunci API, email lain, path lokal) =="
hits=$(git grep --untracked -I -n -i -E "$KW_PATTERN" -- . "${KW_EXCLUDES[@]}" 2>/dev/null || true)
if [ -n "$hits" ]; then say_fail "kata kunci sensitif ditemukan:"; echo "$hits" | indent; else ok "kata kunci sensitif: bersih"; fi
keys=$(git grep --untracked -I -n -E "$KEY_PATTERN" -- . "$SELF" 2>/dev/null || true)
if [ -n "$keys" ]; then say_fail "format kunci/kredensial dikenali:"; echo "$keys" | sed -E 's/(.{70}).*/\1.../' | indent; else ok "format kunci API/kredensial: tidak ada"; fi
mails=$(git grep --untracked -I -n -o -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' -- . "$SELF" 2>/dev/null | grep -Eiv 'users\.noreply\.github\.com' || true)
if [ -n "$mails" ]; then say_fail "alamat email ditemukan:"; echo "$mails" | indent; else ok "email selain noreply: tidak ada"; fi
paths=$(git grep --untracked -I -n -E '[A-Za-z]:\\(Users|laragon)|/home/[a-z]|/Users/[A-Za-z]|laragon' -- . "$SELF" 2>/dev/null || true)
if [ -n "$paths" ]; then say_fail "path lokal ditemukan:"; echo "$paths" | indent; else ok "path lokal: tidak ada"; fi
if [ "$has_commit" -eq 1 ]; then
  # shellcheck disable=SC2046  # sengaja tanpa kutip: daftar hash commit dipecah per spasi
  hist=$(git grep -I -n -i -E "$KW_PATTERN" $(git rev-list --all) -- . "${KW_EXCLUDES[@]}" 2>/dev/null || true)
  # shellcheck disable=SC2046
  hist_k=$(git grep -I -n -E "$KEY_PATTERN" $(git rev-list --all) -- . "$SELF" 2>/dev/null | sed -E 's/(.{70}).*/\1.../' || true)
  if [ -n "$hist$hist_k" ]; then say_fail "pola sensitif ada di RIWAYAT commit:"; printf '%s\n%s\n' "$hist" "$hist_k" | grep -v '^$' | indent; else ok "riwayat commit: bersih"; fi
fi

echo; echo "== 5. Metadata gambar (EXIF / teks tersemat / komentar) =="
PY=""
for c in python3 python py; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c "import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)" >/dev/null 2>&1; then PY="$c"; break; fi
done
if [ -z "$PY" ]; then
  say_warn "Python 3 tidak ditemukan, pemeriksaan metadata dilewati. Cek manual (klik kanan gambar > Properties > Details)."
else
  "$PY" - <<'PYEOF'
import struct
import subprocess
import sys
from pathlib import Path

PNG_BAD = {"eXIf", "tEXt", "zTXt", "iTXt", "tIME"}
JPG_BAD = {0xE1: "APP1 (EXIF/XMP)", 0xED: "APP13 (IPTC)", 0xFE: "COM (komentar)"}

raw = subprocess.run(["git", "ls-files", "-co", "--exclude-standard", "-z"],
                     capture_output=True, check=True).stdout
files = [f.decode("utf-8", "replace") for f in raw.split(b"\0") if f]


def png_found(data):
    found, i = set(), 8
    while i + 8 <= len(data):
        (ln,) = struct.unpack(">I", data[i:i + 4])
        t = data[i + 4:i + 8].decode("latin1")
        if t in PNG_BAD:
            found.add(t)
        i += 12 + ln
    return sorted(found)


def jpg_found(data):
    found, i = set(), 2
    while i + 4 <= len(data):
        if data[i] != 0xFF:
            break
        m = data[i + 1]
        if m == 0xFF:
            i += 1
            continue
        if m in (0xDA, 0xD9):
            break
        (ln,) = struct.unpack(">H", data[i + 2:i + 4])
        if m in JPG_BAD:
            found.add(JPG_BAD[m])
        i += 2 + ln
    return sorted(found)


checked, bad = 0, []
for f in files:
    suf = Path(f).suffix.lower()
    try:
        data = Path(f).read_bytes()
    except OSError:
        continue
    if suf == ".png" and data[:8] == b"\x89PNG\r\n\x1a\n":
        checked += 1
        res = png_found(data)
    elif suf in (".jpg", ".jpeg") and data[:2] == b"\xff\xd8":
        checked += 1
        res = jpg_found(data)
    else:
        continue
    if res:
        bad.append((f, res))

if bad:
    for f, res in bad:
        print(f"  [GAGAL]   {f}: {', '.join(res)}")
    sys.exit(1)
print(f"  [OK]      {checked} gambar diperiksa, tidak ada metadata tersemat")
PYEOF
  rc=$?
  if [ "$rc" -eq 1 ]; then fail=1
  elif [ "$rc" -ne 0 ]; then say_warn "pemeriksaan metadata gagal dijalankan (kode $rc), cek manual."; fi
fi

echo; echo "== 6. Ukuran file (>1 MB) =="
big=$(echo "$files" | while IFS= read -r f; do
  [ -f "$f" ] && [ "$(wc -c < "$f")" -gt 1048576 ] && echo "$f"
done)
if [ -n "$big" ]; then say_warn "file besar, pastikan memang perlu ikut:"; echo "$big" | sed 's/^/             /'; else ok "tidak ada file besar"; fi

echo; echo "== 7. gitleaks (pemindai tambahan, opsional) =="
if command -v gitleaks >/dev/null 2>&1; then
  gitleaks git --staged --redact --no-banner --log-level error --exit-code 2 . >/dev/null 2>&1; r1=$?
  r2=0; [ "$has_commit" -eq 1 ] && { gitleaks git --redact --no-banner --log-level error --exit-code 2 . >/dev/null 2>&1; r2=$?; }
  if [ "$r1" -eq 2 ] || [ "$r2" -eq 2 ]; then say_fail "gitleaks menemukan kebocoran. Detail: gitleaks git --redact -v ."
  elif [ "$r1" -ne 0 ] || [ "$r2" -ne 0 ]; then say_warn "gitleaks gagal dijalankan, cek manual."
  else ok "gitleaks: tidak ada kebocoran"; fi
else
  echo "  [INFO]    gitleaks tidak terpasang (opsional). Pemindaian gitleaks tetap berjalan di CI GitHub."
fi

echo
if [ "$fail" -eq 0 ]; then
  echo "LOLOS. Setelah commit, cek lagi: git log -1 --format='%an <%ae>'"
  [ "$warn" -eq 1 ] && echo "(Ada item [PERIKSA] di atas, cek manual dulu.)"
  exit 0
else
  echo "ADA TEMUAN [GAGAL]. Perbaiki dulu sebelum push."
  exit 1
fi
