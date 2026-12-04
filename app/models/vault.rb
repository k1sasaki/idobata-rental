class Vault < ApplicationRecord
  validates :owner_name, presence: true
  validates :pincode, presence: true

  def self.getGenres(ownerName)
    vault = Vault.where(:owner_name => ownerName).first
    len = vault.genres.length
    if len > 0
      return (vault.genres[1..len]).split(/#/)
    else
      return nil
    end
  end


end
