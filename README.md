# 배움이음 연제

연제구 학습자가 **내 단계와 들은 강좌를 등록**하고, **비슷한 학습자를 찾아 매칭**하고, **배움 그룹**을 만드는 홈페이지입니다. 5명이 모이면 학습동아리 등록이나 찾아가는 강좌를 신청할 수 있습니다.

## 파일
- `index.html`: 빌드 없이 여는 한 파일짜리 홈페이지 (휴대폰 대응)
- `supabase.sql`: Supabase 테이블, 보안(RLS), 예시 데이터
- `DESIGN.md`: 따라 만든 디자인 문서 (getdesign.md · Miro)

## Supabase 연결
1. Supabase 대시보드 > SQL Editor에서 `supabase.sql`을 실행합니다.
2. `index.html`의 `SUPABASE_URL`, `SUPABASE_ANON_KEY`에 프로젝트 주소와 anon 키를 넣습니다.

값을 비워 두면 브라우저에만 저장되는 데모 모드로 동작합니다.

사진: Unsplash (Unsplash License)
