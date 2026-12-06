-- MX batch 1 sign-off
-- Read-only. Expect every column true.
select
 ((select count(*) from public.pv_curated_requirements where document_version_id='b6e832b2-5e6d-4d71-aa03-40cd82f1265f' and curation_key like 'CAT-MX-%')=240) as "g01_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='ee1a68e6-f899-4d9f-af65-97378abea251' and curation_key like 'CAT-MX-%')=76) as "g02_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='2b4b3e46-c604-4375-bf09-1986149a1a87' and curation_key like 'CAT-MX-%')=161) as "g03_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='3bd98d91-8ed7-488a-a4a4-d54400523161' and curation_key like 'CAT-MX-%')=75) as "g04_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='2d7b122b-ec86-413f-97e1-0bf746c5e311' and curation_key like 'CAT-MX-%')=123) as "g05_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='72caa299-8a20-4278-b9c8-081d07dc6e85' and curation_key like 'CAT-MX-%')=109) as "g06_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='cf3abbc2-f857-4669-978e-9907ff8c861d' and curation_key like 'CAT-MX-%')=17) as "g07_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='cf1f627d-0d1f-490d-8417-b7e81da6096d' and curation_key like 'CAT-MX-%')=16) as "g09_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='68734d37-7ea1-426c-a3b5-57b2e88f0c1a' and curation_key like 'CAT-MX-%')=36) as "g10_loaded",
 not exists (select 1 from public.pv_curation_verifications where pass in ('mx-signoff-b1-1','mx-signoff-b1-2')) as not_signed_yet;
