#!/bin/bash

# تنسيق الألوان
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

usage() {
    echo "Usage:"
    echo "  $0 -d domain.com -w dorks.txt"
    echo "  $0 -l targets.txt -w dorks.txt"
    exit 1
}

# معالجة الخيارات (Arguments)
while getopts "d:l:w:" opt; do
    case $opt in
        d) DOMAIN=$OPTARG ;;
        l) TARGET_FILE=$OPTARG ;;
        w) DORK_FILE=$OPTARG ;;
        *) usage ;;
    esac
done

# التحقق من وجود ملف الـ Dorks والمتغيرات
if [ -z "$DORK_FILE" ] || ([ -z "$DOMAIN" ] && [ -z "$TARGET_FILE" ]); then
    usage
fi

# وظيفة الفحص الأساسية
scan_logic() {
    local target=$1
    local dork_file=$2
    
    while read -r dork; do
        # تنظيف وتحويل الـ Dork لرابط DuckDuckGo
        encoded_query=$(python3 -c "import urllib.parse; print(urllib.parse.quote('''site:$target $dork'''))")
        search_url="https://html.duckduckgo.com/html/?q=$encoded_query"

        # استخراج الروابط وفحصها عبر httpx
        # -mc 200 يعني طباعة النتائج التي تعمل فقط (Vulnerable)
        results=$(curl -s -A "Mozilla/5.0" "$search_url" | \
                  grep -oP 'http[s]?://[^"&]+' | \
                  grep "$target" | \
                  grep -v "duckduckgo.com" | \
                  httpx -silent -mc 200 -status-code -content-length -title)

        if [ ! -z "$results" ]; then
            echo -e "${RED}[VULNERABLE FOUND]${NC} Dork: $dork"
            echo -e "$results"
            echo "------------------------------------------------------------"
            echo "[Target: $target] [Dork: $dork] $results" >> exploits_found.txt
        fi
        sleep 1.5 # تأخير بسيط لتجنب الحظر
    done < "$dork_file"
}

echo -e "${YELLOW}[*] Starting Vulnerability Dork Hunter...${NC}"

# التنفيذ بناءً على المدخلات
if [ ! -z "$DOMAIN" ]; then
    echo -e "${GREEN}[+] Target: $DOMAIN${NC}"
    scan_logic "$DOMAIN" "$DORK_FILE"
else
    echo -e "${GREEN}[+] Targets from file: $TARGET_FILE${NC}"
    while read -r line; do
        [[ -z "$line" ]] && continue
        scan_logic "$line" "$DORK_FILE"
    done < "$TARGET_FILE"
fi

echo -e "${YELLOW}[*] Scan Complete. Check exploits_found.txt${NC}"
