require "application_system_test_case"

class WorksTest < ApplicationSystemTestCase
  setup do
    @work = works(:one)
  end

  test "visiting the index" do
    visit works_url
    assert_selector "h1", text: "Works"
  end

  test "creating a Work" do
    visit works_url
    click_on "New Work"

    fill_in "Aka", with: @work.aka
    fill_in "Identifier", with: @work.identifier
    check "Is japanese" if @work.is_japanese
    fill_in "Original title", with: @work.original_title
    fill_in "Release date", with: @work.release_date_id
    fill_in "Sub title", with: @work.sub_title
    fill_in "Tags", with: @work.tags
    click_on "Create Work"

    assert_text "Work was successfully created"
    click_on "Back"
  end

  test "updating a Work" do
    visit works_url
    click_on "Edit", match: :first

    fill_in "Aka", with: @work.aka
    fill_in "Identifier", with: @work.identifier
    check "Is japanese" if @work.is_japanese
    fill_in "Original title", with: @work.original_title
    fill_in "Release date", with: @work.release_date_id
    fill_in "Sub title", with: @work.sub_title
    fill_in "Tags", with: @work.tags
    click_on "Update Work"

    assert_text "Work was successfully updated"
    click_on "Back"
  end

  test "destroying a Work" do
    visit works_url
    page.accept_confirm do
      click_on "Destroy", match: :first
    end

    assert_text "Work was successfully destroyed"
  end
end
