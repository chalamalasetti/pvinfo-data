-- MX batch 1 sign-off
-- Only if needed. Restores the library to its state before this set: rows this set published go back to draft (library revision 'rejected'), rows it withdrew or revised that were published at load go back to their load-time text.
begin;
insert into public.pv_requirement_versions (requirement_key, revision, supersedes, body, review_status, review_note, reviewed_at, document_version_id)
select l.requirement_key, l.revision + 1, l.id, p.body,
  case when exists (select 1 from public.pv_curation_verifications z where z.pass in ('mx-signoff-b1-1','mx-signoff-b1-2') and z.state_before='published' and (z.curated_id=c.id or z.result_curated_id=c.id)) then 'approved' else 'rejected' end, 'Rollback of sign-off set '||'mx-02-signoff', clock_timestamp(), l.document_version_id
from public.pv_curated_requirements c
join lateral (select * from public.pv_requirement_versions x where x.requirement_key=c.requirement_key order by revision desc limit 1) l on true
left join public.pv_requirement_versions p on p.id = coalesce(l.supersedes, l.id)
where c.document_version_id in ('b6e832b2-5e6d-4d71-aa03-40cd82f1265f','ee1a68e6-f899-4d9f-af65-97378abea251','2b4b3e46-c604-4375-bf09-1986149a1a87','3bd98d91-8ed7-488a-a4a4-d54400523161','2d7b122b-ec86-413f-97e1-0bf746c5e311','72caa299-8a20-4278-b9c8-081d07dc6e85','cf3abbc2-f857-4669-978e-9907ff8c861d','cf1f627d-0d1f-490d-8417-b7e81da6096d','68734d37-7ea1-426c-a3b5-57b2e88f0c1a')
  and (c.id in (select result_curated_id from public.pv_curation_verifications where pass in ('mx-signoff-b1-1','mx-signoff-b1-2')) or c.id in (select curated_id from public.pv_curation_verifications where pass in ('mx-signoff-b1-1','mx-signoff-b1-2')))
  ;
update public.pv_curated_requirements c set state=case when v.state_before='published' then 'published' else 'draft' end, decided_at=case when v.state_before='published' then c.decided_at else null end
from (select distinct on (curated_id) curated_id, state_before from public.pv_curation_verifications where pass='mx-signoff-b1-1' order by curated_id, verified_at) v where v.curated_id=c.id and c.document_version_id in ('b6e832b2-5e6d-4d71-aa03-40cd82f1265f','ee1a68e6-f899-4d9f-af65-97378abea251','2b4b3e46-c604-4375-bf09-1986149a1a87','3bd98d91-8ed7-488a-a4a4-d54400523161','2d7b122b-ec86-413f-97e1-0bf746c5e311','72caa299-8a20-4278-b9c8-081d07dc6e85','cf3abbc2-f857-4669-978e-9907ff8c861d','cf1f627d-0d1f-490d-8417-b7e81da6096d','68734d37-7ea1-426c-a3b5-57b2e88f0c1a');
update public.pv_curated_requirements set state='rejected' where id in (select result_curated_id from public.pv_curation_verifications where pass in ('mx-signoff-b1-1','mx-signoff-b1-2') and result_curated_id is not null and result_curated_id <> curated_id);
delete from public.pv_curation_verifications where pass in ('mx-signoff-b1-1','mx-signoff-b1-2');
commit;
