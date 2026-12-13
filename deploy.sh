#!/usr/bin/env bash
# 저장소(kgbin/-)의 index.html 을 main·gh-pages 두 브랜치에 올리고 GitHub Pages 반영을 확인한다.
# 사용: bash deploy.sh
set -u
REPO=kgbin/-
URL="https://kgbin.github.io/-/"
cd "$(dirname "$0")"

echo "== 1) 배포 전 점검"
if ! grep -q "const SAMPLE" index.html; then
  echo "FAIL: index.html 에 샘플 데이터(const SAMPLE)가 없습니다 (다른 파일을 배포하려 합니까?)"
  exit 2
fi
if ! grep -q "스튜디오 플로우" index.html; then
  echo "FAIL: 샘플 매장(스튜디오 플로우) 화면이 아닙니다"
  exit 2
fi
# 공개 저장소에 올리면 안 되는 실데이터 식별 문자열 차단 (스크립트 자체가 그 문자열을 담지 않도록 코드포인트로 만든다)
BLOCK=$(printf '\ubc14\uc774\uce7c|\uc11c\ud604|\ube48\uc11c\uc5f0|\x4c\x59\x4e|\x42\x4f\x42|\x4a\x4f\x4a\x49|\x42\x55\x4d')
leak=$(grep -lE "$BLOCK" index.html README.md 2>/dev/null)
if [ -n "$leak" ]; then
  echo "FAIL: 공개 저장소에 올리면 안 되는 문자열이 있습니다: $leak"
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
  if printf '%s' "$body" 2>/dev/null | grep -q "스튜디오 플로우 · 매장 운영 대시보드"; then
    echo "  [$i] OK (${code}B) — 샘플 매장 화면(스튜디오 플로우) 반영됨"
    printf '%s' "$body" 2>/dev/null | grep -om1 "12,840,000"
    exit 0
  fi
  echo "  [$i] 아직 이전 화면 (${code}B)"
  sleep 5
done
echo "FAIL: 아직 새 화면이 아닙니다"
exit 4
