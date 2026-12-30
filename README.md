# 도매시장 경락가

휴대폰에서 보는 전국 공영도매시장 경락가 페이지입니다. 공공데이터포털의
[전국 공영도매시장 실시간 경매정보](https://www.data.go.kr/data/15141808/openapi.do) API를 사용합니다.

## 구성
- `index.html` 화면 전체 (시장 선택 → 품목 시세 → 산지·법인·낙찰 내역). 주소 끝 `#garak`, `#anyang` 처럼 시장별로 열립니다.
- `scripts/fetch.py` API에서 데이터를 받아 `data/*.json` 으로 저장합니다.
- `scripts/markets.json` 수집할 시장(`active`)과 시장 이름 매칭 글자(`match`)를 적습니다.
- `.github/workflows/update.yml` 매일 한국시간 07:17, 19:17 에 `fetch.py` 를 실행하고 바뀐 데이터를 저장합니다. 08:47·10:17, 20:47·22:17 은 예비 실행으로, 앞 실행이 성공했으면 바로 끝나고 실패했을 때만 다시 받습니다.
- `archive` 브랜치 14일이 지난 낙찰 파일을 옮겨 두는 곳입니다. 화면에서 오래된 날짜를 고르면 여기서 불러옵니다.
- 한 달이 끝나고 이틀이 지나면 `scripts/rollup.py` 가 그달 낙찰 내역을 압축 파일 하나(`MarketPrices-2026-11.tar.gz`, 전체 시장 포함)로 묶어 저장소의 Releases(`archive-2026-11`, 제목 "2026-11월")에 올려 둡니다. 이때는 지우지 않습니다. 화면 검색용으로는 `archive` 브랜치에 180일 동안 남겨 두고, 180일이 지난 달은 릴리스에 파일이 올라가 있는 것을 확인한 뒤에만 `archive` 브랜치에서 지웁니다. 내 컴퓨터에는 Releases 페이지에서 내려받아 보관하세요.

## 처음 한 번
1. Settings → Secrets and variables → Actions 에 `DATA_GO_KR_KEY` (인증키) 등록
2. Settings → Pages → Branch `main` / `(root)` 로 켜기
3. Actions → update-data → Run workflow 로 처음 실행

## 시장 추가
`scripts/markets.json` 의 `active` 에 시장 id 를 추가하면 다음 갱신부터 수집합니다.
도매시장 코드는 처음 실행 때 `data/markets_discovered.json` 에 저장됩니다.

## 수집이 실패할 때

깃허브 서버(해외)에 따라 공공데이터 API 에 연결이 안 되거나 자주 끊깁니다. 받기에 실패하면 워크플로가 새 서버에서 바로 다시 시도합니다(최대 3번). `api-diag` 워크플로를 수동으로 실행하면 그 서버에서 API 응답 속도와 오류를 확인할 수 있습니다.

## PC 에서 수집하기 (한국 회선)

깃허브 서버는 해외에 있어 API 연결이 자주 실패합니다. 윈도우 PC 에서 PowerShell 을 열고 아래 한 줄을 실행하면, 평일 08:30 과 16:30 에 이 PC 가 데이터를 받아 올립니다 (꺼져 있었으면 켜진 뒤에 실행).

    irm https://raw.githubusercontent.com/Sang-Ho-Git/MarketPrices/main/pc/setup.ps1 | iex

인증키는 이 PC 의 사용자 환경변수에만 저장됩니다. 실행 기록은 `pc\last-run.log` 에 남습니다. 예약을 없애려면 작업 스케줄러에서 `MarketPrices` 를 삭제하세요.

PC 는 수집을 마칠 때마다 Releases 의 월별 압축 파일 중 아직 없는 것을 `backup` 폴더에 내려받습니다. 폴더를 옮기려면 PowerShell 에서 `irm https://raw.githubusercontent.com/Sang-Ho-Git/MarketPrices/main/pc/move.ps1 | iex` 를 실행하세요.
