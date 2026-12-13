#!/usr/bin/env bash
# 깃허브 저장소(kgbin/store-dashboard)에 정적 파일을 올리고 GitHub Pages를 켠 뒤 URL이 열릴 때까지 확인한다.
# 사용: bash deploy.sh            (푸시 + Pages 활성화 + 검증)
set -u
REPO=kgbin/store-dashboard
URL="https://kgbin.github.io/store-dashboard/"
cd "$(dirname "$0")"

echo "== 1) 저장소 확인"
if ! gh repo view "$REPO" --json name >/dev/null 2>&1; then
  echo "FAIL: 저장소 $REPO 가 없습니다 (또는 접근 권한 없음)."
  exit 2
fi

echo "== 2) 푸시"
git remote remove origin 2>/dev/null
git remote add origin "https://github.com/$REPO.git"
git push -u origin main 2>&1 | tail -3 || { echo "FAIL: push"; exit 3; }

echo "== 3) Pages 활성화 시도"
if gh api "repos/$REPO/pages" >/dev/null 2>&1; then
  echo "이미 Pages 활성화됨"
else
  gh api -X POST "repos/$REPO/pages" \
    -f "source[branch]=main" -f "source[path]=/" 2>&1 | tail -3
fi
gh api "repos/$REPO/pages" --jq '{status:.status,url:.html_url,source:.source}' 2>&1 | tail -3

echo "== 4) URL 확인 (최대 180초)"
for i in $(seq 1 36); do
  code=$(curl -s -o /tmp/ghpages.html -w '%{http_code}' -L --max-time 20 "$URL")
  size=$(wc -c < /tmp/ghpages.html)
  echo "  [$i] HTTP $code (${size}B)"
  if [ "$code" = "200" ] && [ "$size" -gt 50000 ]; then
    echo "OK: $URL"
    grep -o '스튜디오 플로우' /tmp/ghpages.html | head -1
    exit 0
  fi
  sleep 5
done
echo "FAIL: 아직 200이 아닙니다"
exit 4
