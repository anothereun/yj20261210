-- 이미 supabase.sql을 실행했다면 이 파일만 SQL Editor에서 한 번 더 실행하세요.
-- 웹페이지(anon)가 테이블을 읽고 쓸 수 있게 권한을 줍니다. (어떤 행을 볼 수 있는지는 RLS 정책이 정합니다)
grant usage on schema public to anon, authenticated;
grant select, insert, update on learners to anon, authenticated;
grant insert on learner_contacts to anon, authenticated;            -- 연락처는 등록만, 읽기 불가
grant select, insert, delete on learner_courses to anon, authenticated;
grant select, insert, update on match_requests to anon, authenticated;
grant select, insert, update on study_groups to anon, authenticated;
grant select, insert, delete on group_members to anon, authenticated;
grant select on group_overview to anon, authenticated;
