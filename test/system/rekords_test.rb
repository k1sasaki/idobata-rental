require "application_system_test_case"

class RekordsTest < ApplicationSystemTestCase
  setup do
    @rekord = rekords(:one)
  end

  test "visiting the index" do
    visit rekords_url
    assert_selector "h1", text: "Rekords"
  end

  test "creating a Rekord" do
    visit rekords_url
    click_on "New Rekord"

    fill_in "Density", with: @rekord.density
    fill_in "Language", with: @rekord.language
    fill_in "Play time", with: @rekord.play_time
    fill_in "Position", with: @rekord.position
    fill_in "Super language", with: @rekord.super_language
    fill_in "Work", with: @rekord.work_id
    click_on "Create Rekord"

    assert_text "Rekord was successfully created"
    click_on "Back"
  end

  test "updating a Rekord" do
    visit rekords_url
    click_on "Edit", match: :first

    fill_in "Density", with: @rekord.density
    fill_in "Language", with: @rekord.language
    fill_in "Play time", with: @rekord.play_time
    fill_in "Position", with: @rekord.position
    fill_in "Super language", with: @rekord.super_language
    fill_in "Work", with: @rekord.work_id
    click_on "Update Rekord"

    assert_text "Rekord was successfully updated"
    click_on "Back"
  end

  test "destroying a Rekord" do
    visit rekords_url
    page.accept_confirm do
      click_on "Destroy", match: :first
    end

    assert_text "Rekord was successfully destroyed"
  end
end
