-- PMDA set 07: E2B(R3) points-to-consider amendments 2020-2024. Curated rows of the 4 amendment notices signed off; 36 rows of the 2020 notice checked against the amendments (correct / revise / withdraw); the 5 amendment notices marked current (their changes are in force).
-- Only if needed. Restores the library to its state before this set: rows this set published go back to draft (library revision 'rejected'), rows it withdrew or revised that were published at load go back to their load-time text.
insert into public.pv_requirement_versions (requirement_key, revision, supersedes, body, review_status, review_note, reviewed_at, document_version_id)
select l.requirement_key, l.revision + 1, l.id, p.body,
  case when exists (select 1 from public.pv_curation_verifications z where z.pass in ('pmda-e2bpts-1','pmda-e2bpts-2') and z.state_before='published' and (z.curated_id=c.id or z.result_curated_id=c.id)) then 'approved' else 'rejected' end, 'Rollback of PMDA set 07 sign-off', clock_timestamp(), l.document_version_id
from public.pv_curated_requirements c
join lateral (select * from public.pv_requirement_versions x where x.requirement_key=c.requirement_key order by revision desc limit 1) l on true
left join public.pv_requirement_versions p on p.id = coalesce(l.supersedes, l.id)
where c.document_version_id in ('7595e20f-e8b6-4a29-a915-59960d7531ba','a14fae71-e8c4-455f-a56b-0ddcc03a6c13','1312c239-954e-499c-aa42-733df87abb67','ea50ba82-c71b-4794-9003-a923d96c686d','dea32a22-f3f3-496d-99af-4519aa682de2')
  and (c.id in (select result_curated_id from public.pv_curation_verifications where pass in ('pmda-e2bpts-1','pmda-e2bpts-2')) or c.id in (select curated_id from public.pv_curation_verifications where pass in ('pmda-e2bpts-1','pmda-e2bpts-2')))
  ;
update public.pv_curated_requirements c set state=case when v.state_before='published' then 'published' else 'draft' end, decided_at=case when v.state_before='published' then c.decided_at else null end
from (select distinct on (curated_id) curated_id, state_before from public.pv_curation_verifications where pass='pmda-e2bpts-1' order by curated_id, verified_at) v where v.curated_id=c.id and c.document_version_id in ('7595e20f-e8b6-4a29-a915-59960d7531ba','a14fae71-e8c4-455f-a56b-0ddcc03a6c13','1312c239-954e-499c-aa42-733df87abb67','ea50ba82-c71b-4794-9003-a923d96c686d','dea32a22-f3f3-496d-99af-4519aa682de2');
update public.pv_curated_requirements set state='rejected' where id in (select result_curated_id from public.pv_curation_verifications where pass in ('pmda-e2bpts-1','pmda-e2bpts-2') and result_curated_id is not null and result_curated_id <> curated_id);
delete from public.pv_curation_verifications where pass in ('pmda-e2bpts-1','pmda-e2bpts-2');
update public.pv_documents set source_status='superseded', updated_at=now() where id in ('cat-jp-pmda-2020-12-25-000238219','cat-jp-pmda-2021-07-30-000242135','cat-jp-pmda-2022-06-24-000247081','cat-jp-pmda-2023-03-30-000251923','cat-jp-pmda-2024-03-29-000267758') and source_status='current';
