-- SET kr-02-signoff-b1: independent SME sign-off of Korea MFDS batch 1 (13 documents, 962 rows).
-- Only if needed. Restores the library to its state before this set: rows this set published go back to draft (library revision 'rejected'), rows it withdrew or revised that were published at load go back to their load-time text.
begin;
insert into public.pv_requirement_versions (requirement_key, revision, supersedes, body, review_status, review_note, reviewed_at, document_version_id)
select l.requirement_key, l.revision + 1, l.id, p.body,
  case when exists (select 1 from public.pv_curation_verifications z where z.pass in ('kr-signoff-b1-1','kr-signoff-b1-2') and z.state_before='published' and (z.curated_id=c.id or z.result_curated_id=c.id)) then 'approved' else 'rejected' end, 'Rollback of sign-off set '||'kr-02-signoff-b1', clock_timestamp(), l.document_version_id
from public.pv_curated_requirements c
join lateral (select * from public.pv_requirement_versions x where x.requirement_key=c.requirement_key order by revision desc limit 1) l on true
left join public.pv_requirement_versions p on p.id = coalesce(l.supersedes, l.id)
where c.document_version_id in ('86cb48fa-6cbd-4a0e-8325-42dad243e9a7','32339162-8c6b-4dea-9e53-47999cfd833b','09594af2-8b48-4278-9d9f-c1d521d0e443','7385d510-000d-4106-be08-b504be4ec017','c67ae924-01a5-4ed4-8e55-0dad5b2cf956','ae401ab8-06b5-43a1-95b6-18c2595e8fa2','d09d0251-5557-47fb-8106-9c6866022268','2a2210ec-475a-4712-acb9-735d570b2ff5','fc5be787-9890-470d-a3de-d76725802a21','b897b632-fa67-4949-868c-18aa7141d2f8','5e563b4f-827a-4d03-a551-47bb68d589fa','0a72a1e8-a4b0-4b32-9d97-4187a6c0be02','6959f8cb-4438-4dbb-aa28-1f2d30f82055')
  and (c.id in (select result_curated_id from public.pv_curation_verifications where pass in ('kr-signoff-b1-1','kr-signoff-b1-2')) or c.id in (select curated_id from public.pv_curation_verifications where pass in ('kr-signoff-b1-1','kr-signoff-b1-2')))
  ;
update public.pv_curated_requirements c set state=case when v.state_before='published' then 'published' else 'draft' end, decided_at=case when v.state_before='published' then c.decided_at else null end
from (select distinct on (curated_id) curated_id, state_before from public.pv_curation_verifications where pass='kr-signoff-b1-1' order by curated_id, verified_at) v where v.curated_id=c.id and c.document_version_id in ('86cb48fa-6cbd-4a0e-8325-42dad243e9a7','32339162-8c6b-4dea-9e53-47999cfd833b','09594af2-8b48-4278-9d9f-c1d521d0e443','7385d510-000d-4106-be08-b504be4ec017','c67ae924-01a5-4ed4-8e55-0dad5b2cf956','ae401ab8-06b5-43a1-95b6-18c2595e8fa2','d09d0251-5557-47fb-8106-9c6866022268','2a2210ec-475a-4712-acb9-735d570b2ff5','fc5be787-9890-470d-a3de-d76725802a21','b897b632-fa67-4949-868c-18aa7141d2f8','5e563b4f-827a-4d03-a551-47bb68d589fa','0a72a1e8-a4b0-4b32-9d97-4187a6c0be02','6959f8cb-4438-4dbb-aa28-1f2d30f82055');
update public.pv_curated_requirements set state='rejected' where id in (select result_curated_id from public.pv_curation_verifications where pass in ('kr-signoff-b1-1','kr-signoff-b1-2') and result_curated_id is not null and result_curated_id <> curated_id);
delete from public.pv_curation_verifications where pass in ('kr-signoff-b1-1','kr-signoff-b1-2');
commit;
