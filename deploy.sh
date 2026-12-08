#!/usr/bin/env bash
# 곰이네놀이터 홈페이지 배포 — gomjinart.github.io (main 브랜치 루트)
# 사용: bash work/gomsplayground-pages/deploy.sh [owner] [repo]
# 전제: gh 토큰이 owner 계정의 것이고, 저장소 생성·push·Pages 권한이 있어야 한다.
set -euo pipefail

OWNER="${1:-gomjinart}"
REPO="${2:-gomjinart.github.io}"
PAGES_URL="https://${OWNER}.github.io/"

echo "== 1. 인증 계정 확인 =="
gh api user --jq .login

cd "$(dirname "$0")"

echo "== 2. 저장소 확인/생성 =="
if gh api "repos/${OWNER}/${REPO}" >/dev/null 2>&1; then
  echo "저장소 존재: ${OWNER}/${REPO}"
else
  gh repo create "${OWNER}/${REPO}" --public --description "곰이네놀이터 공식 홈페이지"
  echo "저장소 생성: ${OWNER}/${REPO}"
fi

echo "== 3. push =="
git remote remove origin >/dev/null 2>&1 || true
git remote add origin "https://github.com/${OWNER}/${REPO}.git"
git push -u origin main

echo "== 4. GitHub Pages 활성화 (main / 루트) =="
if gh api "repos/${OWNER}/${REPO}/pages" >/dev/null 2>&1; then
  echo "Pages 이미 활성화됨"
  gh api -X PUT "repos/${OWNER}/${REPO}/pages" -f "source[branch]=main" -f "source[path]=/" >/dev/null || true
else
  gh api -X POST "repos/${OWNER}/${REPO}/pages" -f "source[branch]=main" -f "source[path]=/" >/dev/null
  echo "Pages 생성 요청 완료"
fi

echo "== 5. 빌드 대기 =="
for i in $(seq 1 40); do
  status=$(gh api "repos/${OWNER}/${REPO}/pages" --jq .status 2>/dev/null || echo unknown)
  echo "  [${i}] status=${status}"
  [ "$status" = "built" ] && break
  sleep 10
done

echo "== 6. 접속 확인 =="
echo "index: $(curl -s -o /dev/null -w '%{http_code} %{size_download}' "$PAGES_URL")"
for f in assets/logo.png assets/led_clock.jpg assets/bear_footer_crop.png assets/plate.jpg assets/wedding_set.jpg; do
  echo "$f: $(curl -s -o /dev/null -w '%{http_code} %{size_download}' "${PAGES_URL}${f}")"
done
