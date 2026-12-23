-- 원본 태그 수가 음수이거나, 태그 목록이 있는데 count가 NULL이면 해당 원본 행을 반환합니다.
-- 태그 목록이 비어 있는 행의 NULL count는 허용하며, 반환된 행이 있으면 dbt 테스트가 실패합니다.
select
    post_id,
    tagged_insta_id,
    tagged_insta_id_cnt
from {{ source('instagram_raw', 'instagram_posts') }}
where tagged_insta_id_cnt < 0
   or (
       tagged_insta_id is not null
       and trim(tagged_insta_id) <> ''
       and tagged_insta_id_cnt is null
   )
