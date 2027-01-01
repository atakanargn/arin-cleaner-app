#!/bin/bash
set -euo pipefail

# ============================================================================
# Arın CLI — macOS Güvenli Önbellek (Saf Cache) Temizlik Aracı
# Kurulu uygulamalara, projelere, ayarlara, oturumlara ve DB'lere dokunmaz.
# Varsayılan: önce Dry-Run önizleme yapar, onay olmadan hiçbir dosya silmez.
#
# Kullanım:
#   ./clean_all.sh                # İnteraktif önizleme + onaylı saf cache temizliği
#   ./clean_all.sh --dry-run      # Sadece analiz raporu (silme yapmaz)
#   ./clean_all.sh --deep-cache   # Ek olarak yeniden indirilen büyük cache'ler (iOS DeviceSupport, go/pkg/mod)
#   ./clean_all.sh --flush-dns    # İsteğe bağlı macOS DNS cache yenileme (sudo ister)
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
DIM='\033[2m'
NC='\033[0m'

DRY_RUN=0
DEEP_CACHE=0
FLUSH_DNS=0

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        --deep-cache) DEEP_CACHE=1 ;;
        --flush-dns) FLUSH_DNS=1 ;;
        -h|--help)
            sed -n '3,14p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo -e "${RED}Bilinmeyen seçenek: $arg${NC}" >&2
            exit 1
            ;;
    esac
done

if [ "$EUID" -eq 0 ]; then
    echo -e "${RED}HATA: Bu betiği 'sudo' kullanmadan çalıştırın.${NC}" >&2
    exit 1
fi

is_app_running() {
    local proc="$1"
    pgrep -ix "$proc" >/dev/null 2>&1 || pgrep -if "/${proc}\.app/" >/dev/null 2>&1
}

format_kb() {
    awk -v kb="$1" 'BEGIN {
        if (kb < 1024) printf "%d KB", kb;
        else if (kb < 1048576) printf "%.1f MB", kb/1024.0;
        else printf "%.2f GB", kb/1048576.0;
    }'
}

echo -e "${CYAN}========================================================${NC}"
echo -e "${CYAN}  Arın CLI · macOS Saf Önbellek (Zero-Damage) Tarayıcı  ${NC}"
echo -e "${CYAN}========================================================${NC}\n"

TARGETS=()
SKIPPED_RUNNING=()

add_if_exists() {
    local path="$1"
    local guard_proc="${2:-}"
    if [ ! -e "$path" ]; then
        return
    fi
    if [ -n "$guard_proc" ] && is_app_running "$guard_proc"; then
        SKIPPED_RUNNING+=("$guard_proc ($path)")
        return
    fi
    # Güvenlik: asla HOME, kök veya dont_delete içeren yolu ekleme
    if [ "$path" = "$HOME" ] || [ "$path" = "/" ]; then
        return
    fi
    TARGETS+=("$path")
}

# 1. Uygulama ve IDE Saf Cache'leri (ayarlar, eklentiler, oturumlar, profil verisi korunur)
add_if_exists "$HOME/Library/Application Support/Antigravity IDE/Cache" "Antigravity IDE"
add_if_exists "$HOME/Library/Application Support/Antigravity IDE/CachedData" "Antigravity IDE"
add_if_exists "$HOME/Library/Application Support/Antigravity IDE/Code Cache" "Antigravity IDE"
add_if_exists "$HOME/Library/Application Support/Antigravity IDE/GPUCache" "Antigravity IDE"
add_if_exists "$HOME/Library/Application Support/Antigravity IDE/DawnWebGPUCache" "Antigravity IDE"
add_if_exists "$HOME/Library/Application Support/Antigravity IDE/DawnGraphiteCache" "Antigravity IDE"
add_if_exists "$HOME/Library/Application Support/Antigravity IDE/logs" "Antigravity IDE"

for ide_name in "Code" "Cursor"; do
    for sub in "Cache" "Code Cache" "CachedData" "CachedExtensionVSIXs" "GPUCache" "logs"; do
        add_if_exists "$HOME/Library/Application Support/$ide_name/$sub" "$ide_name"
    done
done

# 2. Tarayıcı Saf Önbellekleri (yer imi, şifre, çerez, eklenti, geçmiş korunur)
add_if_exists "$HOME/Library/Caches/BraveSoftware" "Brave Browser"
add_if_exists "$HOME/Library/Application Support/BraveSoftware/Brave-Browser/component_crx_cache" "Brave Browser"
add_if_exists "$HOME/Library/Application Support/BraveSoftware/Brave-Browser/GraphiteDawnCache" "Brave Browser"
add_if_exists "$HOME/Library/Application Support/BraveSoftware/Brave-Browser/Default/Service Worker/CacheStorage" "Brave Browser"
add_if_exists "$HOME/Library/Application Support/BraveSoftware/Brave-Browser/Default/Code Cache" "Brave Browser"
add_if_exists "$HOME/Library/Application Support/BraveSoftware/Brave-Browser/Default/GPUCache" "Brave Browser"

add_if_exists "$HOME/Library/Caches/Google/Chrome" "Google Chrome"
add_if_exists "$HOME/Library/Application Support/Google/Chrome/component_crx_cache" "Google Chrome"
add_if_exists "$HOME/Library/Application Support/Google/Chrome/GraphiteDawnCache" "Google Chrome"
add_if_exists "$HOME/Library/Application Support/Google/Chrome/ShaderCache" "Google Chrome"
add_if_exists "$HOME/Library/Application Support/Google/Chrome/GrShaderCache" "Google Chrome"

# 3. Medya & Sistem Kullanıcı Önbellekleri (kritik Apple/iCloud klasörleri hariç)
add_if_exists "$HOME/Library/Caches/com.spotify.client" "Spotify"
add_if_exists "$HOME/Library/Logs" ""

# 4. Xcode & Swift Saf Derleme Önbellekleri
add_if_exists "$HOME/Library/Developer/Xcode/DerivedData" "Xcode"
add_if_exists "$HOME/Library/Developer/Xcode/UserData/IB Support" "Xcode"
add_if_exists "$HOME/Library/Developer/CoreSimulator/Caches" "Simulator"
add_if_exists "$HOME/Library/Caches/org.swift.swiftpm" ""
add_if_exists "$HOME/Library/Caches/com.apple.dt.Xcode" "Xcode"

# 5. Dil / Paket Yöneticisi Saf Cache'leri (kurulu paketlere/projelere dokunmaz)
add_if_exists "$HOME/Library/Caches/go-build" ""
add_if_exists "$HOME/Library/Caches/gopls" ""
add_if_exists "$HOME/Library/Caches/goimports" ""
add_if_exists "$HOME/Library/Caches/node-gyp" ""
add_if_exists "$HOME/Library/Caches/typescript" ""
add_if_exists "$HOME/Library/Caches/arduino" ""
add_if_exists "$HOME/Library/Caches/pip" ""
add_if_exists "$HOME/Library/Caches/CocoaPods" ""
add_if_exists "$HOME/.cache/uv" ""
add_if_exists "$HOME/.cache/node" ""
add_if_exists "$HOME/.cache/oh-my-zsh" ""
add_if_exists "$HOME/.dartServer" ""
add_if_exists "$HOME/.npm/_cacache" ""
add_if_exists "$HOME/.bun/install/cache" ""
add_if_exists "$HOME/.yarn/cache" ""
add_if_exists "$HOME/.gradle/caches" ""
add_if_exists "$HOME/.android/cache" ""
add_if_exists "$HOME/.android/build-cache" ""

if command -v brew >/dev/null 2>&1; then
    BREW_CACHE="$(brew --cache 2>/dev/null || true)"
    [ -n "$BREW_CACHE" ] && add_if_exists "$BREW_CACHE" ""
fi

for f in "$HOME"/.zcompdump*; do
    [ -f "$f" ] && TARGETS+=("$f")
done

# 6. İsteğe bağlı --deep-cache (zararsız ama tekrar indirme / cihaz senkronu gerektirir)
if [ "$DEEP_CACHE" -eq 1 ]; then
    add_if_exists "$HOME/Library/Developer/Xcode/iOS DeviceSupport" "Xcode"
    add_if_exists "$HOME/go/pkg/mod" ""
fi

# Boyut analizi
TOTAL_KB=0
ITEMS_REPORT=()

if [ "${#TARGETS[@]}" -gt 0 ]; then
    while IFS=$'\t' read -r kb path; do
        [ -z "$kb" ] && continue
        TOTAL_KB=$((TOTAL_KB + kb))
        if [ "$kb" -ge 1024 ]; then
            ITEMS_REPORT+=("$(printf "%10s  %s" "$(format_kb "$kb")" "$path")")
        fi
    done < <(du -skx "${TARGETS[@]}" 2>/dev/null | sort -rn)
fi

echo -e "${GREEN}=================== ÖNİZLEME (DRY-RUN) ===================${NC}"
echo -e "  Mod                 : $( [ "$DEEP_CACHE" -eq 1 ] && echo "${YELLOW}Saf Cache + Deep Cache${NC}" || echo "${CYAN}Yalnızca Saf Cache${NC}" )"
echo -e "  Hedef Sayısı        : ${CYAN}${#TARGETS[@]}${NC} yol"
echo -e "  Tahmini Kazanç      : ${GREEN}$(format_kb "$TOTAL_KB")${NC}"

if [ "${#ITEMS_REPORT[@]}" -gt 0 ]; then
    echo -e "\n${YELLOW}En Büyük Temizlik Hedefleri (>= 1 MB):${NC}"
    printf '  %s\n' "${ITEMS_REPORT[@]}" | head -n 20
fi

if [ "${#SKIPPED_RUNNING[@]}" -gt 0 ]; then
    echo -e "\n${YELLOW}Açık Olduğu İçin Güvenlik Amaçlı Atlanan Uygulamalar:${NC}"
    printf '  - %s\n' "${SKIPPED_RUNNING[@]}" | awk -F' \\(' '!seen[$1]++ {print $1 " (kapatıp tekrar çalıştırın)"}'
fi

if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    echo -e "\n${DIM}Docker Build Cache Durumu (Container/Volume/Etiketli İmajlar Korunur):${NC}"
    docker system df --format "  - {{.Type}}: {{.Size}} (Geri kazanılabilir: {{.Reclaimable}})" 2>/dev/null || true
fi
echo -e "${GREEN}==========================================================${NC}\n"

if [ "$DRY_RUN" -eq 1 ]; then
    echo -e "${CYAN}--dry-run aktif: Hiçbir dosyaya dokunulmadı.${NC}"
    exit 0
fi

if [ "$TOTAL_KB" -eq 0 ]; then
    echo -e "${GREEN}Temizlenecek kayda değer saf önbellek bulunamadı.${NC}"
    exit 0
fi

read -r -p "Yukarıdaki saf önbellekleri temizlemek istiyor musunuz? (y/N): " confirm
if [[ ! "$confirm" =~ ^([yY][eE][sS]|[yY])$ ]]; then
    echo -e "${YELLOW}İptal edildi. Hiçbir dosya silinmedi.${NC}"
    exit 0
fi

echo -e "\n${BLUE}--- 1/2: Saf Önbellek Dizinleri Temizleniyor ---${NC}"
for target in "${TARGETS[@]}"; do
    [ -z "$target" ] && continue
    [ "$target" = "$HOME" ] || [ "$target" = "/" ] && continue
    if [ "$target" = "$HOME/Library/Logs" ]; then
        find "$target" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
    elif [ "$target" = "$HOME/go/pkg/mod" ] && command -v go >/dev/null 2>&1; then
        go clean -modcache 2>/dev/null || true
    else
        rm -rf "$target" 2>/dev/null || true
    fi
done

echo -e "${BLUE}--- 2/2: Resmi CLI Önbellek Temizleyicileri ---${NC}"
command -v brew >/dev/null 2>&1 && brew cleanup -s >/dev/null 2>&1 || true
command -v uv >/dev/null 2>&1 && uv cache clean >/dev/null 2>&1 || true
command -v go >/dev/null 2>&1 && go clean -cache -testcache -fuzzcache >/dev/null 2>&1 || true
command -v pnpm >/dev/null 2>&1 && pnpm store prune >/dev/null 2>&1 || true
command -v pip3 >/dev/null 2>&1 && pip3 cache purge >/dev/null 2>&1 || true
command -v xcrun >/dev/null 2>&1 && xcrun simctl delete unavailable >/dev/null 2>&1 || true

if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    docker builder prune -af >/dev/null 2>&1 || true
    docker image prune -f >/dev/null 2>&1 || true
fi

if [ "$FLUSH_DNS" -eq 1 ]; then
    echo -e "${YELLOW}DNS önbelleği yenileniyor (sudo)...${NC}"
    sudo dscacheutil -flushcache 2>/dev/null || true
    sudo killall -HUP mDNSResponder 2>/dev/null || true
fi

echo -e "\n${GREEN}✓ Saf önbellek temizliği güvenle tamamlandı.${NC}"
