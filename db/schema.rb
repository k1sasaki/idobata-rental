# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# Note that this schema.rb definition is the authoritative source for your
# database schema. If you need to create the application database on another
# system, you should be using db:schema:load, not running all the migrations
# from scratch. The latter is a flawed and unsustainable approach (the more migrations
# you'll amass, the slower it'll run and the greater likelihood for issues).
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema.define(version: 2026_09_12_000001) do

  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "actors", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "appreciations", force: :cascade do |t|
    t.string "means"
    t.integer "saw_day_id"
    t.integer "evaluation"
    t.text "memo"
    t.integer "work_id"
    t.integer "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "castings", force: :cascade do |t|
    t.integer "credit_order"
    t.string "temp_work_name"
    t.integer "work_id"
    t.integer "character_id"
    t.integer "actor_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "temp_actor_name"
    t.integer "work_order"
  end

  create_table "characters", force: :cascade do |t|
    t.integer "order"
    t.string "temp_part_name"
    t.text "desc"
    t.text "nifty_words"
    t.string "skill"
    t.string "feature"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "credits", force: :cascade do |t|
    t.bigint "work_id", null: false
    t.bigint "participant_id", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["participant_id"], name: "index_credits_on_participant_id"
    t.index ["work_id"], name: "index_credits_on_work_id"
  end

  create_table "media", force: :cascade do |t|
    t.string "identity_name"
    t.integer "size"
    t.integer "bought_day_id"
    t.string "storage_site"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "medium_type"
    t.string "medium_kind"
  end

  create_table "participants", force: :cascade do |t|
    t.string "aka", collation: "ja-x-icu"
    t.text "desc"
    t.boolean "deceased"
    t.integer "birth_day_id"
    t.integer "death_day_id"
    t.integer "real_name_id"
    t.integer "business_name_id"
    t.integer "work_id"
    t.integer "actor_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "yomi", collation: "ja-x-icu"
  end

  create_table "rekords", force: :cascade do |t|
    t.integer "position"
    t.string "language"
    t.string "super_language"
    t.integer "play_time"
    t.string "density"
    t.integer "work_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "medium_id"
    t.string "temp_medium_name"
    t.integer "rekorded_day_id"
    t.string "condition"
  end

  create_table "relativelinks", force: :cascade do |t|
    t.string "name"
    t.string "url"
    t.text "remarks"
    t.integer "order"
    t.integer "work_id"
    t.integer "participant_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "thatdays", force: :cascade do |t|
    t.string "certainly"
    t.string "use"
    t.date "exact_day"
    t.integer "year"
    t.integer "month"
    t.integer "day"
    t.integer "years_ago"
    t.integer "based_day_id"
    t.integer "generation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.string "kind"
    t.string "name"
    t.string "mail"
    t.string "pincode"
    t.datetime "recently_use_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "vaults", force: :cascade do |t|
    t.string "owner_name"
    t.string "pincode"
    t.datetime "start_date"
    t.datetime "recently_use_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "genres"
  end

  create_table "works", force: :cascade do |t|
    t.string "aka", collation: "ja-x-icu"
    t.boolean "is_japanese"
    t.string "original_title"
    t.string "identifier"
    t.string "sub_title"
    t.integer "release_date_id"
    t.text "tags"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "series_name"
    t.string "series_serial"
    t.string "yomi", collation: "ja-x-icu"
  end

end
