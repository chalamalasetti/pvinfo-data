-- MX batch 2 sign-off
-- Read-only. Expect every column true.
select
 ((select count(*) from public.pv_curated_requirements where document_version_id='dfdb4b23-065c-4973-93ab-4794b66c164b' and ordinal<5000)=205) as "n01_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='f811332b-5c5e-465d-94fa-d5fdb9fc5b69' and ordinal<5000)=132) as "n02_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='155a8166-f1a2-49dc-b3c1-a447803bdcfd' and ordinal<5000)=31) as "n03_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='df6e819b-56c2-4373-8261-ac3a47792ca7' and ordinal<5000)=43) as "n04_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='4141f8d6-e780-4d30-abb7-9c8720af9792' and ordinal<5000)=33) as "n05_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='4a5c6883-b5df-4970-9ca1-bd5abb4d13ca' and ordinal<5000)=10) as "n06_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='56de092d-92dd-4fe9-9849-e4679b9a821b' and ordinal<5000)=94) as "n07_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='d13e5d8e-cb51-47e9-939d-a0bb8d81ada4' and ordinal<5000)=24) as "g08_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='cceb70a5-6b17-409f-b941-70bd6b22d7c3' and ordinal<5000)=33) as "g11_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='c0ce307f-5786-4f97-be94-8c1aa16b7f63' and ordinal<5000)=193) as "h01_loaded",
 not exists (select 1 from public.pv_curation_verifications where pass in ('mx-signoff-b2-1','mx-signoff-b2-2')) as not_signed_yet;
