-- =========================================================
-- 배움이음 연제 : Supabase 테이블
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여넣고 Run 하세요.
-- 기획서의 흐름(내 배움 등록 → 학습자 찾기 → 매칭 → 그룹 만들기)을 그대로 담습니다.
-- =========================================================

create extension if not exists pgcrypto;

-- 1) 학습자 : 내 단계, 관심 분야, 동네, 가능한 시간
create table if not exists learners (
  id          uuid primary key default gen_random_uuid(),
  nickname    text not null check (char_length(nickname) between 1 and 20),
  dong        text not null,                       -- 거제1동 … 연산9동, 온라인
  field       text not null,                       -- 디지털·AI, 인문·글쓰기 …
  level       text not null check (level in ('기초','중급','심화','전문가')),
  times       text[] not null default '{}',        -- {평일 낮, 평일 저녁, 주말}
  goal        text,                                -- 취미, 자격 취득, 창업, 강사 활동
  intro       text check (char_length(intro) <= 200),
  online_ok   boolean not null default false,      -- 온라인 모임 가능
  created_at  timestamptz not null default now()
);

-- 2) 연락처 : 공개 목록과 분리. 누구도 화면에서 읽을 수 없고, 담당자만 대시보드에서 확인
create table if not exists learner_contacts (
  learner_id  uuid primary key references learners(id) on delete cascade,
  phone       text,
  agreed      boolean not null default false,      -- 개인정보 수집 동의
  created_at  timestamptz not null default now()
);

-- 3) 내가 들은 강좌 (나의 배움 기록)
create table if not exists learner_courses (
  id          uuid primary key default gen_random_uuid(),
  learner_id  uuid not null references learners(id) on delete cascade,
  course_name text not null,
  level       text not null check (level in ('기초','중급','심화','전문가')),
  status      text not null default '수료' check (status in ('수강중','수료')),
  created_at  timestamptz not null default now()
);

-- 4) 매칭 요청 : '함께해요' → 상대가 수락/거절
create table if not exists match_requests (
  id            uuid primary key default gen_random_uuid(),
  from_learner  uuid not null references learners(id) on delete cascade,
  to_learner    uuid not null references learners(id) on delete cascade,
  message       text check (char_length(message) <= 200),
  status        text not null default '대기' check (status in ('대기','수락','거절')),
  created_at    timestamptz not null default now(),
  unique (from_learner, to_learner),
  check (from_learner <> to_learner)
);

-- 5) 배움 그룹 : 5명이 모이면 학습동아리 등록 · 찾아가는 강좌 신청
create table if not exists study_groups (
  id           uuid primary key default gen_random_uuid(),
  name         text not null check (char_length(name) between 1 and 30),
  field        text not null,
  level        text not null check (level in ('기초','중급','심화','전문가')),
  dong         text not null,
  schedule     text,                                -- 예: 매주 화 저녁 7시
  description  text check (char_length(description) <= 300),
  max_members  int not null default 8 check (max_members between 2 and 30),
  leader_id    uuid references learners(id) on delete set null,
  status       text not null default '모집중'
               check (status in ('모집중','동아리 신청','찾아가는 강좌 신청','활동중')),
  created_at   timestamptz not null default now()
);

create table if not exists group_members (
  group_id    uuid not null references study_groups(id) on delete cascade,
  learner_id  uuid not null references learners(id) on delete cascade,
  joined_at   timestamptz not null default now(),
  primary key (group_id, learner_id)
);

-- 그룹 + 인원 수를 한 번에 보는 뷰
create or replace view group_overview
with (security_invoker = on) as
select g.*, coalesce(count(m.learner_id), 0)::int as member_count
from study_groups g
left join group_members m on m.group_id = g.id
group by g.id;

create index if not exists learners_field_idx  on learners(field);
create index if not exists courses_learner_idx on learner_courses(learner_id);
create index if not exists match_to_idx        on match_requests(to_learner);
create index if not exists members_group_idx   on group_members(group_id);

-- =========================================================
-- 보안(RLS)
-- 시범 운영용 설정입니다. 로그인 없이 누구나 등록·조회·신청할 수 있습니다.
-- 정식 운영 때는 Supabase Auth(카카오 로그인 등)를 붙이고
-- "본인 것만 수정" 정책으로 바꾸세요.
-- =========================================================
alter table learners         enable row level security;
alter table learner_contacts enable row level security;
alter table learner_courses  enable row level security;
alter table match_requests   enable row level security;
alter table study_groups     enable row level security;
alter table group_members    enable row level security;

-- 학습자: 보기·등록·수정
create policy "learners read"   on learners for select using (true);
create policy "learners insert" on learners for insert with check (true);
create policy "learners update" on learners for update using (true) with check (true);

-- 연락처: 등록만 가능, 읽기 정책 없음 → 화면에서는 절대 조회되지 않음
create policy "contacts insert" on learner_contacts for insert with check (agreed = true);

-- 배움 기록
create policy "courses read"   on learner_courses for select using (true);
create policy "courses insert" on learner_courses for insert with check (true);
create policy "courses delete" on learner_courses for delete using (true);

-- 매칭: 보기·요청·수락/거절
create policy "match read"   on match_requests for select using (true);
create policy "match insert" on match_requests for insert with check (status = '대기');
create policy "match update" on match_requests for update using (true)
  with check (status in ('수락','거절'));

-- 그룹
create policy "groups read"   on study_groups for select using (true);
create policy "groups insert" on study_groups for insert with check (status = '모집중');
create policy "groups update" on study_groups for update using (true) with check (true);

create policy "members read"   on group_members for select using (true);
create policy "members insert" on group_members for insert with check (true);
create policy "members delete" on group_members for delete using (true);

-- 테이블 권한: 최근 Supabase는 SQL로 만든 테이블에 자동으로 권한을 주지 않으므로 직접 부여
grant usage on schema public to anon, authenticated;
grant select, insert, update on learners to anon, authenticated;
grant insert on learner_contacts to anon, authenticated;            -- 읽기 권한 없음
grant select, insert, delete on learner_courses to anon, authenticated;
grant select, insert, update on match_requests to anon, authenticated;
grant select, insert, update on study_groups to anon, authenticated;
grant select, insert, delete on group_members to anon, authenticated;
grant select on group_overview to anon, authenticated;

-- =========================================================
-- 예시 데이터 (원하지 않으면 아래를 지우고 실행)
-- =========================================================
insert into learners (id, nickname, dong, field, level, times, goal, intro, online_ok) values
 ('11111111-1111-1111-1111-111111111111','연산동 해바라기','연산5동','디지털·AI','중급','{평일 저녁,주말}','자격 취득','스마트폰 활용 중급까지 들었어요. AI로 사진 정리하는 법을 같이 공부하고 싶어요.',true),
 ('22222222-2222-2222-2222-222222222222','거제동 책벌레','거제2동','인문·글쓰기','심화','{평일 낮}','강사 활동','자서전 쓰기 심화반 수료. 동네 어르신 글쓰기 모임을 만들고 싶어요.',false),
 ('33333333-3333-3333-3333-333333333333','토요일의 목수','연산9동','생활공예·창업','기초','{주말}','창업','목공 기초반을 막 시작했어요. 주말에 같이 연습할 분!',false),
 ('44444444-4444-4444-4444-444444444444','온천천 산책러','연산2동','디지털·AI','중급','{평일 저녁}','취미','엑셀·한글 중급 수료. 저녁에 온라인으로도 괜찮아요.',true),
 ('55555555-5555-5555-5555-555555555555','배움 멘토 김선생','거제1동','디지털·AI','전문가','{평일 낮,평일 저녁}','강사 활동','디지털 강사 10년차. 기초·중급 그룹 멘토 해드려요.',true)
on conflict do nothing;

insert into learner_courses (learner_id, course_name, level, status) values
 ('11111111-1111-1111-1111-111111111111','스마트폰 첫걸음','기초','수료'),
 ('11111111-1111-1111-1111-111111111111','스마트폰 사진·영상 편집','중급','수료'),
 ('22222222-2222-2222-2222-222222222222','나의 인생 이야기 쓰기','심화','수료'),
 ('44444444-4444-4444-4444-444444444444','생활 엑셀','중급','수료'),
 ('55555555-5555-5555-5555-555555555555','디지털 강사 양성과정','전문가','수료');

insert into study_groups (id, name, field, level, dong, schedule, description, max_members, leader_id) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','AI 사진정리 스터디','디지털·AI','중급','연산5동','매주 목 저녁 7시','스마트폰 사진을 AI로 정리하고 앨범 만들기',8,'11111111-1111-1111-1111-111111111111'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','거제동 인생글방','인문·글쓰기','심화','거제2동','격주 화 오전 10시','각자의 인생 이야기를 써서 문집으로 엮어요',10,'22222222-2222-2222-2222-222222222222')
on conflict do nothing;

insert into group_members (group_id, learner_id) values
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','11111111-1111-1111-1111-111111111111'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','44444444-4444-4444-4444-444444444444'),
 ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','55555555-5555-5555-5555-555555555555'),
 ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','22222222-2222-2222-2222-222222222222')
on conflict do nothing;
