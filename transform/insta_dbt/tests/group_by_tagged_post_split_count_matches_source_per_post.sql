-- 게시물별 태그 분리 행 수와 원본 tagged_insta_id_cnt가 다르면 게시물과 차이를 반환합니다.
-- dbt 데이터 테스트는 반환된 행이 있으면 실패합니다.
with source_rows as (
    select
        post_id,
        brand_name,
        tagged_insta_id,
        tagged_insta_id_cnt
    from {{ source('instagram_raw', 'instagram_posts') }}
    where tagged_insta_id is not null
      and trim(tagged_insta_id) <> ''
),
split_rows as (
    select
        source_rows.post_id,
        source_rows.brand_name,
        trim(tags.tagged_account_raw) as tagged_account_raw
    from source_rows
    cross join unnest(string_split(tagged_insta_id, ',')) as tags(tagged_account_raw)
    where tags.tagged_account_raw is not null
      and trim(tags.tagged_account_raw) <> ''
),
source_counts as (
    select
        post_id,
        brand_name,
        sum(coalesce(try_cast(tagged_insta_id_cnt as bigint), 0)) as original_tag_count
    from source_rows
    group by post_id, brand_name
),
split_counts as (
    select
        post_id,
        brand_name,
        count(*) as split_row_count
    from split_rows
    group by post_id, brand_name
),
comparison as (
    select
        coalesce(source_counts.post_id, split_counts.post_id) as post_id,
        coalesce(source_counts.brand_name, split_counts.brand_name) as brand_name,
        coalesce(split_counts.split_row_count, 0) as split_row_count,
        coalesce(source_counts.original_tag_count, 0) as original_tag_count
    from source_counts
    full outer join split_counts
        on source_counts.post_id is not distinct from split_counts.post_id
       and source_counts.brand_name is not distinct from split_counts.brand_name
)

select
    post_id,
    brand_name,
    split_row_count,
    original_tag_count,
    split_row_count - original_tag_count as difference
from comparison
where split_row_count <> original_tag_count
