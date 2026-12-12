# The plan's history (owner, 2026-12-09): from which date the user's plan was which split with which
# weekdays, so the calendar judges an old week by the plan it had. Each user starts with the plan they
# have now, from the day they joined: weeks before the history began are judged as they were.
class CreatePlanVersions < ActiveRecord::Migration[8.1]
  def up
    create_table :plan_versions do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :split, foreign_key: { on_delete: :nullify }
      t.date :starts_on, null: false
      t.jsonb :weekdays, null: false, default: {}
      t.timestamps
    end
    add_index :plan_versions, %i[user_id starts_on], unique: true

    # The plan now: the active split, or else the first one (User#current_split).
    execute <<~SQL.squish
      INSERT INTO plan_versions (user_id, split_id, starts_on, weekdays, created_at, updated_at)
      SELECT users.id, plan.id, users.created_at::date,
             COALESCE((SELECT jsonb_object_agg(workout_days.weekday::text, workout_days.id)
                       FROM workout_days WHERE workout_days.split_id = plan.id), '{}'::jsonb),
             NOW(), NOW()
      FROM users
      LEFT JOIN LATERAL (SELECT splits.id FROM splits WHERE splits.user_id = users.id
                         ORDER BY splits.id = users.active_split_id DESC NULLS LAST, splits.id LIMIT 1) plan ON true
    SQL
  end

  def down
    drop_table :plan_versions
  end
end
