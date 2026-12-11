-- pgTAP suite for P44 (20261211100000_p44_admin_deactivate_agent.sql):
-- public.admin_deactivate_agent().
--
-- What must hold:
--   * service-role call flips the agent to inactive and writes an audit row
--   * an admin cannot deactivate themselves
--   * anon and authenticated cannot execute it at all (rule 4)

begin;
create extension if not exists pgtap with schema extensions;

select plan(6);

insert into public.organizations (id, name) values
  ('00000000-0000-0000-0000-0000000043e1', 'p43_org');

insert into public.invitations (email, org_id, upline_id, role, token_hash, created_by) values
  ('p43_admin@example.com', '00000000-0000-0000-0000-0000000043e1', null, 'leader',    'p43-tok-1', null),
  ('p43_assoc@example.com', '00000000-0000-0000-0000-0000000043e1', null, 'associate', 'p43-tok-2', null);

insert into auth.users (id, email, raw_user_meta_data, aud, role) values
  ('00000000-0000-0000-0000-0000000043a1', 'p43_admin@example.com', '{}', 'authenticated', 'authenticated'),
  ('00000000-0000-0000-0000-0000000043a2', 'p43_assoc@example.com', '{}', 'authenticated', 'authenticated');

update public.agents set role = 'admin' where id = '00000000-0000-0000-0000-0000000043a1';

select ok(
  not has_function_privilege('anon', 'public.admin_deactivate_agent(uuid, uuid)', 'execute'),
  'anon cannot execute admin_deactivate_agent'
);
select ok(
  not has_function_privilege('authenticated', 'public.admin_deactivate_agent(uuid, uuid)', 'execute'),
  'authenticated cannot execute admin_deactivate_agent'
);

select lives_ok(
  $$ select public.admin_deactivate_agent('00000000-0000-0000-0000-0000000043a1',
                                          '00000000-0000-0000-0000-0000000043a2') $$,
  'service role can deactivate an agent'
);
select is(
  (select status::text from public.agents where id = '00000000-0000-0000-0000-0000000043a2'),
  'inactive',
  'the agent is now inactive'
);
select is(
  (select count(*)::int from public.audit_log
    where action = 'agent.deactivated'
      and entity_id = '00000000-0000-0000-0000-0000000043a2'
      and actor_id = '00000000-0000-0000-0000-0000000043a1'),
  1,
  'the deactivation is audited with the admin as actor'
);
select throws_ok(
  $$ select public.admin_deactivate_agent('00000000-0000-0000-0000-0000000043a1',
                                          '00000000-0000-0000-0000-0000000043a1') $$,
  'P0001',
  'you cannot deactivate yourself',
  'an admin cannot deactivate themselves'
);

select * from finish();
rollback;
