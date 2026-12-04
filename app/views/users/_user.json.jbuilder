json.extract! user, :id, :kind, :name, :mail, :pincode, :recently_use_date, :created_at, :updated_at
json.url user_url(user, format: :json)
