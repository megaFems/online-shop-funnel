-- Fails if any period has a move more than once, or is missing one of the five moves.
select period, count(*) as moves, count(distinct move) as distinct_moves
from {{ ref('mart_recovery') }}
group by period
having count(*) != 5 or count(distinct move) != 5
