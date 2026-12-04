class User < ApplicationRecord
  validates :name, presence: true
  # validates :name, uniqueness: true
  validates :pincode, presence: true
  # mailは使わない(名前とパスコードだけで足りるため、入力も表示も求めない)


  def concateName()
    return self.name
  end

  def hasAppreciation?()
    if Appreciation.where(:user_id => self.id).size > 0
      true
    else
      false
    end
  end



  def self.buildUserList()
    list = Hash.new
    User.all.order(name: "ASC").each do |user|
      # nameにメールアドレスのドメイン部分を連結してキーとする
      list[user.concateName()] = user.id
    end
    return list
  end



end
