{{config(materialized='view')}}
-- Description: 태그된 인스타그램 계정별로 그룹화하여 각 태그된 계정에 대한 정보를 추출하는 모델
-- null 값 제외 
with base as (
    select
        post_id
        ,insta_id
        ,insta_name
        ,brand_name
        ,brand_id
        ,post_date
        ,full_link
        ,tagged_insta_id
        ,tagged_insta_id_cnt

    from {{ source('instagram_raw', 'instagram_posts') }}
    where tagged_insta_id is not null
      and trim(tagged_insta_id) <> ''
),
-- 태그된 인스타그램 ID를 ','로 분리하여 배열로 변환
split as (
    select
        post_id
        ,insta_id
        ,insta_name
        ,brand_name
        ,brand_id
        ,post_date
        ,full_link
        ,tagged_insta_id_cnt
        ,string_split(tagged_insta_id, ',') as tag_arr
    from base
),
-- 배열로 변환된 태그된 인스타그램 ID를 각 행으로 확장하여 태그된 계정별로 그룹화
flattened as (
    select
        post_id
        ,insta_id
        ,insta_name
        ,brand_name
        ,brand_id
        ,post_date
        ,full_link
        ,tag_pos
        ,trim(tagged_account_raw) as tagged_account_raw
    from split
    cross join unnest(tag_arr) with ordinality as t(tagged_account_raw, tag_pos)
),
-- 태그된 계정에서 '@' 기호 제거 및 소문자로 변환하여 정리
clean as (
  select
    tag_pos,
    post_id,
    insta_id,
    insta_name,
    brand_name,
    brand_id,
    post_date,
    full_link,
    lower(
      rtrim(
          regexp_replace(tagged_account_raw, '^@', ''),
          '.'
      )
    ) as tagged_account
  from flattened
  where tagged_account_raw is not null
    and tagged_account_raw <> ''
),
-- 최종 결과에서 각 태그된 계정에 대한 고유한 식별자 생성 및 필요한 정보 선택
final as (
    select
        md5(
            concat_ws(
                '||',
                post_id,
                tag_pos::varchar,
                tagged_account
            )
        ) as pk_tagged_post,
        tag_pos,
        post_id,
        insta_id,
        insta_name,
        brand_name,
        brand_id,
        post_date,
        full_link,
        tagged_account
    from clean
)

select * from final
