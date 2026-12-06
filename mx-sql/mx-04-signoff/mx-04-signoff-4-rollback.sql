-- MX batch 2 sign-off
-- Only if needed. Restores the library to its state before this set: rows this set published go back to draft (library revision 'rejected'), rows it withdrew or revised that were published at load go back to their load-time text.
begin;
insert into public.pv_requirement_versions (requirement_key, revision, supersedes, body, review_status, review_note, reviewed_at, document_version_id)
select l.requirement_key, l.revision + 1, l.id, p.body,
  case when exists (select 1 from public.pv_curation_verifications z where z.pass in ('mx-signoff-b2-1','mx-signoff-b2-2') and z.state_before='published' and (z.curated_id=c.id or z.result_curated_id=c.id)) then 'approved' else 'rejected' end, 'Rollback of sign-off set '||'mx-04-signoff', clock_timestamp(), l.document_version_id
from public.pv_curated_requirements c
join lateral (select * from public.pv_requirement_versions x where x.requirement_key=c.requirement_key order by revision desc limit 1) l on true
left join public.pv_requirement_versions p on p.id = coalesce(l.supersedes, l.id)
where c.document_version_id in ('dfdb4b23-065c-4973-93ab-4794b66c164b','f811332b-5c5e-465d-94fa-d5fdb9fc5b69','155a8166-f1a2-49dc-b3c1-a447803bdcfd','df6e819b-56c2-4373-8261-ac3a47792ca7','4141f8d6-e780-4d30-abb7-9c8720af9792','4a5c6883-b5df-4970-9ca1-bd5abb4d13ca','56de092d-92dd-4fe9-9849-e4679b9a821b','d13e5d8e-cb51-47e9-939d-a0bb8d81ada4','cceb70a5-6b17-409f-b941-70bd6b22d7c3','c0ce307f-5786-4f97-be94-8c1aa16b7f63')
  and (c.id in (select result_curated_id from public.pv_curation_verifications where pass in ('mx-signoff-b2-1','mx-signoff-b2-2')) or c.id in (select curated_id from public.pv_curation_verifications where pass in ('mx-signoff-b2-1','mx-signoff-b2-2')))
  ;
update public.pv_curated_requirements c set state=case when v.state_before='published' then 'published' else 'draft' end, decided_at=case when v.state_before='published' then c.decided_at else null end
from (select distinct on (curated_id) curated_id, state_before from public.pv_curation_verifications where pass='mx-signoff-b2-1' order by curated_id, verified_at) v where v.curated_id=c.id and c.document_version_id in ('dfdb4b23-065c-4973-93ab-4794b66c164b','f811332b-5c5e-465d-94fa-d5fdb9fc5b69','155a8166-f1a2-49dc-b3c1-a447803bdcfd','df6e819b-56c2-4373-8261-ac3a47792ca7','4141f8d6-e780-4d30-abb7-9c8720af9792','4a5c6883-b5df-4970-9ca1-bd5abb4d13ca','56de092d-92dd-4fe9-9849-e4679b9a821b','d13e5d8e-cb51-47e9-939d-a0bb8d81ada4','cceb70a5-6b17-409f-b941-70bd6b22d7c3','c0ce307f-5786-4f97-be94-8c1aa16b7f63');
update public.pv_curated_requirements set state='rejected' where id in (select result_curated_id from public.pv_curation_verifications where pass in ('mx-signoff-b2-1','mx-signoff-b2-2') and result_curated_id is not null and result_curated_id <> curated_id);
delete from public.pv_curation_verifications where pass in ('mx-signoff-b2-1','mx-signoff-b2-2');
commit;
