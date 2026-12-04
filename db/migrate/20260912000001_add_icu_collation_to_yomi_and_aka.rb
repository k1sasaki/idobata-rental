class AddIcuCollationToYomiAndAka < ActiveRecord::Migration[5.2]
  def up
    execute %(ALTER TABLE works ALTER COLUMN aka TYPE varchar COLLATE "ja-x-icu")
    execute %(ALTER TABLE works ALTER COLUMN yomi TYPE varchar COLLATE "ja-x-icu")
    execute %(ALTER TABLE participants ALTER COLUMN aka TYPE varchar COLLATE "ja-x-icu")
    execute %(ALTER TABLE participants ALTER COLUMN yomi TYPE varchar COLLATE "ja-x-icu")
  end

  def down
    execute %(ALTER TABLE works ALTER COLUMN aka TYPE varchar)
    execute %(ALTER TABLE works ALTER COLUMN yomi TYPE varchar)
    execute %(ALTER TABLE participants ALTER COLUMN aka TYPE varchar)
    execute %(ALTER TABLE participants ALTER COLUMN yomi TYPE varchar)
  end
end
