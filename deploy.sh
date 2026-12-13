#!/usr/bin/env bash
# 저장소(kgbin/-)의 index.html 을 main·gh-pages 두 브랜치에 올리고 GitHub Pages 반영을 확인한다.
# 사용: bash deploy.sh
set -u
REPO=kgbin/-
URL="https://kgbin.github.io/-/"
cd "$(dirname "$0")"

echo "== 1) 배포 전 점검"
if ! grep -q "const DEFAULT_DATA" index.html; then
  echo "FAIL: index.html 에 DEFAULT_DATA 가 없습니다 (다른 파일을 배포하려 합니까?)"
  exit 2
fi

echo "== 2) main 푸시"
git push origin main 2>&1 | tail -3 || { echo "FAIL: main push"; exit 3; }

echo "== 3) gh-pages 푸시 (GitHub Pages 소스 브랜치)"
git push origin main:gh-pages 2>&1 | tail -3 || { echo "FAIL: gh-pages push"; exit 3; }

echo "== 4) Pages 상태"
gh api "repos/$REPO/pages" --jq '{status:.status,branch:.source.branch,url:.html_url}' 2>&1 | tail -2

echo "== 5) URL 내용 확인 (최대 240초, 캐시 회피)"
for i in $(seq 1 48); do
  body=$(curl -s -L --max-time 20 "$URL?cb=$(date +%s)$i")
  code=$(printf '%s' "$body" | wc -c)
  if printf '%s' "$body" | grep -q "바이칼휘트니스 서현점 운영 대시보드"; then
    echo "  [$i] OK (${code}B) — 바이칼휘트니스 서현점 기본값 반영됨"
    printf '%s' "$body" | grep -o "42,941,740" | head -1
    exit 0
  fi
  echo "  [$i] 아직 이전 화면 (${code}B)"
  sleep 5
done
echo "FAIL: 아직 새 화면이 아닙니다"
exit 4
