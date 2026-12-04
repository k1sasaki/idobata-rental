require "application_system_test_case"

class RelativelinksTest < ApplicationSystemTestCase
  setup do
    @relativelink = relativelinks(:one)
  end

  test "visiting the index" do
    visit relativelinks_url
    assert_selector "h1", text: "Relativelinks"
  end

  test "creating a Relativelink" do
    visit relativelinks_url
    click_on "New Relativelink"

    fill_in "Name", with: @relativelink.name
    fill_in "Order", with: @relativelink.order
    fill_in "Participant", with: @relativelink.participant_id
    fill_in "Remarks", with: @relativelink.remarks
    fill_in "Url", with: @relativelink.url
    fill_in "Work", with: @relativelink.work_id
    click_on "Create Relativelink"

    assert_text "Relativelink was successfully created"
    click_on "Back"
  end

  test "updating a Relativelink" do
    visit relativelinks_url
    click_on "Edit", match: :first

    fill_in "Name", with: @relativelink.name
    fill_in "Order", with: @relativelink.order
    fill_in "Participant", with: @relativelink.participant_id
    fill_in "Remarks", with: @relativelink.remarks
    fill_in "Url", with: @relativelink.url
    fill_in "Work", with: @relativelink.work_id
    click_on "Update Relativelink"

    assert_text "Relativelink was successfully updated"
    click_on "Back"
  end

  test "destroying a Relativelink" do
    visit relativelinks_url
    page.accept_confirm do
      click_on "Destroy", match: :first
    end

    assert_text "Relativelink was successfully destroyed"
  end
end
