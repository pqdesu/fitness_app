# A set's rest is now the rest after it, saved by Stop on the set it followed (owner, 2026-12-08); it was the
# rest before it, saved on the next set. Each rest moves one set up: a set takes the next set's rest, the
# last set has none, and a first set's old rest (before any set) is dropped, as the owner asked. A rest
# stopped but not yet given to a set goes onto the exercise's last set. Its down moves the rests back down,
# but what up dropped stays dropped. master (sharing the development database) shows each rest one set early
# once this has run.
class MoveRestsToTheSetBefore < ActiveRecord::Migration[8.1]
  def up
    shift("LEAD")
    execute <<~SQL.squish
      UPDATE workout_sets s
      SET rest_seconds = ROUND(EXTRACT(EPOCH FROM (e.rest_ended_at - e.rest_started_at))), rest_approx = FALSE
      FROM workout_log_exercises e
      WHERE s.workout_log_exercise_id = e.id
        AND e.rest_started_at IS NOT NULL AND e.rest_ended_at IS NOT NULL
        AND s.id = (SELECT id FROM workout_sets WHERE workout_log_exercise_id = e.id ORDER BY set_number DESC, id DESC LIMIT 1)
    SQL
    # Only a lift's (an exercise with sets): a cardio timer's end waits for its Add form.
    execute <<~SQL.squish
      UPDATE workout_log_exercises e SET rest_started_at = NULL, rest_ended_at = NULL
      WHERE e.rest_started_at IS NOT NULL AND e.rest_ended_at IS NOT NULL
        AND EXISTS (SELECT 1 FROM workout_sets WHERE workout_log_exercise_id = e.id)
    SQL
  end

  def down
    shift("LAG")
  end

  private

  # Each set takes the rest of the set after it (LEAD) or before it (LAG) in the same logged exercise.
  def shift(neighbour)
    execute <<~SQL.squish
      UPDATE workout_sets s
      SET rest_seconds = n.rest, rest_approx = COALESCE(n.approx, FALSE)
      FROM (
        SELECT id,
               #{neighbour}(rest_seconds) OVER w AS rest,
               #{neighbour}(rest_approx) OVER w AS approx
        FROM workout_sets
        WINDOW w AS (PARTITION BY workout_log_exercise_id ORDER BY set_number, id)
      ) n
      WHERE s.id = n.id
        AND (s.rest_seconds IS DISTINCT FROM n.rest OR s.rest_approx IS DISTINCT FROM COALESCE(n.approx, FALSE))
    SQL
  end
end
