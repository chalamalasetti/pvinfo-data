-- SET kr-05-signoff-b2: independent SME sign-off of Korea MFDS past editions (Annex 4-3 2016, re-examination standard 2023; 81 rows).
-- Only if needed. Restores the library to its state before this set: rows this set published go back to draft (library revision 'rejected'), rows it withdrew or revised that were published at load go back to their load-time text.
begin;
insert into public.pv_requirement_versions (requirement_key, revision, supersedes, body, review_status, review_note, reviewed_at, document_version_id)
select l.requirement_key, l.revision + 1, l.id, p.body,
  case when exists (select 1 from public.pv_curation_verifications z where z.pass in ('kr-signoff-b2-1','kr-signoff-b2-2') and z.state_before='published' and (z.curated_id=c.id or z.result_curated_id=c.id)) then 'approved' else 'rejected' end, 'Rollback of sign-off set '||'kr-05-signoff-b2', clock_timestamp(), l.document_version_id
from public.pv_curated_requirements c
join lateral (select * from public.pv_requirement_versions x where x.requirement_key=c.requirement_key order by revision desc limit 1) l on true
left join public.pv_requirement_versions p on p.id = coalesce(l.supersedes, l.id)
where c.document_version_id in ('8458ea26-211a-4420-88b3-ac5fe41d276e','6c20f00d-9664-4afc-a165-84f73a751c0f')
  and (c.id in (select result_curated_id from public.pv_curation_verifications where pass in ('kr-signoff-b2-1','kr-signoff-b2-2')) or c.id in (select curated_id from public.pv_curation_verifications where pass in ('kr-signoff-b2-1','kr-signoff-b2-2')))
  ;
update public.pv_curated_requirements c set state=case when v.state_before='published' then 'published' else 'draft' end, decided_at=case when v.state_before='published' then c.decided_at else null end
from (select distinct on (curated_id) curated_id, state_before from public.pv_curation_verifications where pass='kr-signoff-b2-1' order by curated_id, verified_at) v where v.curated_id=c.id and c.document_version_id in ('8458ea26-211a-4420-88b3-ac5fe41d276e','6c20f00d-9664-4afc-a165-84f73a751c0f');
update public.pv_curated_requirements set state='rejected' where id in (select result_curated_id from public.pv_curation_verifications where pass in ('kr-signoff-b2-1','kr-signoff-b2-2') and result_curated_id is not null and result_curated_id <> curated_id);
delete from public.pv_curation_verifications where pass in ('kr-signoff-b2-1','kr-signoff-b2-2');
commit;
