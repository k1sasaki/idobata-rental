require "application_system_test_case"

class ThatdaysTest < ApplicationSystemTestCase
  setup do
    @thatday = thatdays(:one)
  end

  test "visiting the index" do
    visit thatdays_url
    assert_selector "h1", text: "Thatdays"
  end

  test "creating a Thatday" do
    visit thatdays_url
    click_on "New Thatday"

    fill_in "Based day", with: @thatday.based_day_id
    fill_in "Certainly", with: @thatday.certainly
    fill_in "Day", with: @thatday.day
    fill_in "Exact day", with: @thatday.exact_day
    fill_in "Generation", with: @thatday.generation
    fill_in "Month", with: @thatday.month
    fill_in "Use", with: @thatday.use
    fill_in "Year", with: @thatday.year
    fill_in "Years ago", with: @thatday.years_ago
    click_on "Create Thatday"

    assert_text "Thatday was successfully created"
    click_on "Back"
  end

  test "updating a Thatday" do
    visit thatdays_url
    click_on "Edit", match: :first

    fill_in "Based day", with: @thatday.based_day_id
    fill_in "Certainly", with: @thatday.certainly
    fill_in "Day", with: @thatday.day
    fill_in "Exact day", with: @thatday.exact_day
    fill_in "Generation", with: @thatday.generation
    fill_in "Month", with: @thatday.month
    fill_in "Use", with: @thatday.use
    fill_in "Year", with: @thatday.year
    fill_in "Years ago", with: @thatday.years_ago
    click_on "Update Thatday"

    assert_text "Thatday was successfully updated"
    click_on "Back"
  end

  test "destroying a Thatday" do
    visit thatdays_url
    page.accept_confirm do
      click_on "Destroy", match: :first
    end

    assert_text "Thatday was successfully destroyed"
  end
end
