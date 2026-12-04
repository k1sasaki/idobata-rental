require "application_system_test_case"

class VaultsTest < ApplicationSystemTestCase
  setup do
    @vault = vaults(:one)
  end

  test "visiting the index" do
    visit vaults_url
    assert_selector "h1", text: "Vaults"
  end

  test "creating a Vault" do
    visit vaults_url
    click_on "New Vault"

    fill_in "Owner name", with: @vault.owner_name
    fill_in "Pincode", with: @vault.pincode
    fill_in "Recently use date", with: @vault.recently_use_date
    fill_in "Start date", with: @vault.start_date
    click_on "Create Vault"

    assert_text "Vault was successfully created"
    click_on "Back"
  end

  test "updating a Vault" do
    visit vaults_url
    click_on "Edit", match: :first

    fill_in "Owner name", with: @vault.owner_name
    fill_in "Pincode", with: @vault.pincode
    fill_in "Recently use date", with: @vault.recently_use_date
    fill_in "Start date", with: @vault.start_date
    click_on "Update Vault"

    assert_text "Vault was successfully updated"
    click_on "Back"
  end

  test "destroying a Vault" do
    visit vaults_url
    page.accept_confirm do
      click_on "Destroy", match: :first
    end

    assert_text "Vault was successfully destroyed"
  end
end
