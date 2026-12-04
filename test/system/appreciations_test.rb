require "application_system_test_case"

class AppreciationsTest < ApplicationSystemTestCase
  setup do
    @appreciation = appreciations(:one)
  end

  test "visiting the index" do
    visit appreciations_url
    assert_selector "h1", text: "Appreciations"
  end

  test "creating a Appreciation" do
    visit appreciations_url
    click_on "New Appreciation"

    fill_in "Evaluation", with: @appreciation.evaluation
    fill_in "Means", with: @appreciation.means
    fill_in "Memo", with: @appreciation.memo
    fill_in "Saw day", with: @appreciation.saw_day_id
    fill_in "User", with: @appreciation.user_id
    fill_in "Work", with: @appreciation.work_id
    click_on "Create Appreciation"

    assert_text "Appreciation was successfully created"
    click_on "Back"
  end

  test "updating a Appreciation" do
    visit appreciations_url
    click_on "Edit", match: :first

    fill_in "Evaluation", with: @appreciation.evaluation
    fill_in "Means", with: @appreciation.means
    fill_in "Memo", with: @appreciation.memo
    fill_in "Saw day", with: @appreciation.saw_day_id
    fill_in "User", with: @appreciation.user_id
    fill_in "Work", with: @appreciation.work_id
    click_on "Update Appreciation"

    assert_text "Appreciation was successfully updated"
    click_on "Back"
  end

  test "destroying a Appreciation" do
    visit appreciations_url
    page.accept_confirm do
      click_on "Destroy", match: :first
    end

    assert_text "Appreciation was successfully destroyed"
  end
end
