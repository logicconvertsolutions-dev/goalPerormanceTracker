-- P44: let an admin deactivate an agent from /admin/agents.
--
-- Admins could only *re*activate (admin_reactivate_agent) or hard-delete.
-- The existing deactivate_agent() can't serve them: it requires the target
-- to be in the caller's downline and filters on the caller's org_id, and an
-- admin has neither (org_id/upline_id are nulled on promotion). So inactive
-- members kept getting the scheduled notification emails -- the drain
-- (api/cron/notifications/drain) already skips status <> 'active', there was
-- just no admin path to set it.
--
-- Same shape as admin_reactivate_agent: service-role only, called from a
-- Server Action that checks role = 'admin' + MFA and passes the actor id.
-- The guard_agent_privileged_columns trigger lets the write through because
-- auth.uid() is null under the service role.

create or replace function public.admin_deactivate_agent(p_actor_id uuid, p_agent_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare v_org uuid;
begin
  if p_actor_id = p_agent_id then
    raise exception 'you cannot deactivate yourself';
  end if;
  select org_id into v_org from public.agents where id = p_agent_id;
  if not found then
    raise exception 'agent not found';
  end if;

  update public.agents set status = 'inactive' where id = p_agent_id;

  insert into public.audit_log (org_id, actor_id, action, entity, entity_id, metadata)
  values (v_org, p_actor_id, 'agent.deactivated', 'agent', p_agent_id::text, '{}'::jsonb);
end $$;

alter function public.admin_deactivate_agent(uuid, uuid) owner to postgres;

-- Rule 4: name anon and authenticated explicitly, not just PUBLIC.
revoke all on function public.admin_deactivate_agent(uuid, uuid) from public, anon, authenticated;
grant execute on function public.admin_deactivate_agent(uuid, uuid) to service_role;
