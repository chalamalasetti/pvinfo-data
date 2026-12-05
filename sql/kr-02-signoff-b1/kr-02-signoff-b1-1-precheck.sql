-- SET kr-02-signoff-b1: independent SME sign-off of Korea MFDS batch 1 (13 documents, 962 rows).
-- Read-only. Expect every column true.
select
 ((select count(*) from public.pv_curated_requirements where document_version_id='86cb48fa-6cbd-4a0e-8325-42dad243e9a7')=30) as "k01_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='32339162-8c6b-4dea-9e53-47999cfd833b')=65) as "k02_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='09594af2-8b48-4278-9d9f-c1d521d0e443')=46) as "k03_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='7385d510-000d-4106-be08-b504be4ec017')=28) as "k04_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='c67ae924-01a5-4ed4-8e55-0dad5b2cf956')=337) as "k05_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='ae401ab8-06b5-43a1-95b6-18c2595e8fa2')=203) as "k06_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='d09d0251-5557-47fb-8106-9c6866022268')=17) as "k07_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='2a2210ec-475a-4712-acb9-735d570b2ff5')=53) as "k08_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='fc5be787-9890-470d-a3de-d76725802a21')=31) as "k09_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='b897b632-fa67-4949-868c-18aa7141d2f8')=60) as "k10_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='5e563b4f-827a-4d03-a551-47bb68d589fa')=29) as "k11_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='0a72a1e8-a4b0-4b32-9d97-4187a6c0be02')=27) as "k12_loaded",
 ((select count(*) from public.pv_curated_requirements where document_version_id='6959f8cb-4438-4dbb-aa28-1f2d30f82055')=36) as "k13_loaded",
 not exists (select 1 from public.pv_curation_verifications where pass in ('kr-signoff-b1-1','kr-signoff-b1-2')) as not_signed_yet;
