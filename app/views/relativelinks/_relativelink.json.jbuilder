json.extract! relativelink, :id, :name, :url, :remarks, :order, :work_id, :participant_id, :created_at, :updated_at
json.url relativelink_url(relativelink, format: :json)
