-- SET kr-05-signoff-b2: independent SME sign-off of Korea MFDS past editions (Annex 4-3 2016, re-examination standard 2023; 81 rows).
-- Read-only. Expect every column true.
select
 ((select count(*) from public.pv_curated_requirements where document_version_id='8458ea26-211a-4420-88b3-ac5fe41d276e')=43) as "h01_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='6c20f00d-9664-4afc-a165-84f73a751c0f')=38) as "h02_loaded",
 not exists (select 1 from public.pv_curation_verifications where pass in ('kr-signoff-b2-1','kr-signoff-b2-2')) as not_signed_yet;
