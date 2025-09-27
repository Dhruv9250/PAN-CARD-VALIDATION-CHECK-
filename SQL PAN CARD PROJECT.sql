create table stg_pan_number_dataset (
 pan_number    text
);

select * from stg_pan_number_dataset;

--Identify and handle missing data 

select * from stg_pan_number_dataset where pan_number is null;

 -- check for duplicates
 select pan_number,count(1)
  from stg_pan_number_dataset
 group by pan_number
 having count(1) >1;

 -- handle trailing  spaces 
 select *
 from stg_pan_number_dataset
 where pan_number<> trim (pan_number);

 -- Correct letter case
 select *
 from stg_pan_number_dataset
 where pan_number<> upper(pan_number);

 --cleaned PAn numbers
 select distinct upper (trim(pan_number)) as pan_number
 from stg_pan_number_dataset
 where pan_number is not null
 and trim(pan_number)<> '';

 

 -- function to check if adjacent characters are the same -
  CREATE OR REPLACE FUNCTION fn_check_adjacent_characters(p_str TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    FOR i IN 1 .. (LENGTH(p_str) - 1) LOOP
        IF SUBSTRING(p_str, i, 1) = SUBSTRING(p_str, i + 1, 1) THEN
            RETURN TRUE;  
        END IF;
    END LOOP;
    RETURN FALSE;
END;
$$;

    select  fn_check_adjacent_characters('ZZOVO')

-- funtion to check if sequential characters are use	
  CREATE OR REPLACE FUNCTION fn_check_sequential_characters(p_str TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    FOR i IN 1 .. (LENGTH(p_str) - 1) LOOP
        IF  ascii(SUBSTRING(p_str, i+1, 1)) - ascii( SUBSTRING(p_str, i, 1))<>1
		THEN
            RETURN false;  
        END IF;
    END LOOP;
    RETURN true;
END;
$$;

 select fn_check_sequential_characters('ABCDg')

-- Regular Expression to validate the pattern or structure of PAN Numbers 
select *
from stg_pan_number_dataset
where pan_number ~ '^[A-Z]{5}[0-9]{4}[A-z]$'


-- Valid and invalid Pan categorised
create or replace view vw_valid_invalid_pans
as
with cte_cleaned_pan as
( select distinct upper (trim(pan_number)) as pan_number
 from stg_pan_number_dataset
 where pan_number is not null
 and trim(pan_number)<> ''
),

 cte_valid_pans as(
 select *
 from cte_cleaned_pan
 where fn_check_adjacent_characters(pan_number)= false
 and fn_check_sequential_characters( substring(pan_number,1,5)) = false
 and fn_check_sequential_characters( substring(pan_number,6,4)) = false
 and pan_number ~ '^[A-Z]{5}[0-9]{4}[A-z]$')

 select cln.pan_number,
 case  when  vld.pan_number is not null
 then'valid pan' else 'invalid pan'
 end as status
 from cte_cleaned_pan cln
  left join cte_valid_pans vld
  on vld.pan_number= cln.pan_number

  select * from vw_valid_invalid_pans

 -- summary
 with cte as(
select(
        select count(*) from stg_pan_number_dataset
) as total_processed_records,
  count(*) filter (where status = 'valid') as total_valid_pans,
       count(*) filter (where status = 'invalid') as total_invalid_pans
 from vw_valid_invalid_pans)

 select  total_processed_records,total_valid_pans,total_invalid_pans,(total_processed_records -(total_valid_pans +total_invalid_pans))as
 total_missing_pans
 from cte;