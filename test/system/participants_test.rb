require "application_system_test_case"

class ParticipantsTest < ApplicationSystemTestCase
  setup do
    @participant = participants(:one)
  end

  test "visiting the index" do
    visit participants_url
    assert_selector "h1", text: "Participants"
  end

  test "creating a Participant" do
    visit participants_url
    click_on "New Participant"

    fill_in "Actor", with: @participant.actor_id
    fill_in "Aka", with: @participant.aka
    fill_in "Author", with: @participant.author_id
    fill_in "Birth day", with: @participant.birth_day_id
    fill_in "Business name", with: @participant.business_name_id
    fill_in "Character", with: @participant.character_id
    fill_in "Death day", with: @participant.death_day_id
    check "Deceased" if @participant.deceased
    fill_in "Desc", with: @participant.desc
    fill_in "Director", with: @participant.director_id
    fill_in "Distributor", with: @participant.distributor_id
    fill_in "Player", with: @participant.player_id
    fill_in "Producer", with: @participant.producer_id
    fill_in "Real name", with: @participant.real_name_id
    fill_in "Role", with: @participant.role
    fill_in "Work", with: @participant.work_id
    click_on "Create Participant"

    assert_text "Participant was successfully created"
    click_on "Back"
  end

  test "updating a Participant" do
    visit participants_url
    click_on "Edit", match: :first

    fill_in "Actor", with: @participant.actor_id
    fill_in "Aka", with: @participant.aka
    fill_in "Author", with: @participant.author_id
    fill_in "Birth day", with: @participant.birth_day_id
    fill_in "Business name", with: @participant.business_name_id
    fill_in "Character", with: @participant.character_id
    fill_in "Death day", with: @participant.death_day_id
    check "Deceased" if @participant.deceased
    fill_in "Desc", with: @participant.desc
    fill_in "Director", with: @participant.director_id
    fill_in "Distributor", with: @participant.distributor_id
    fill_in "Player", with: @participant.player_id
    fill_in "Producer", with: @participant.producer_id
    fill_in "Real name", with: @participant.real_name_id
    fill_in "Role", with: @participant.role
    fill_in "Work", with: @participant.work_id
    click_on "Update Participant"

    assert_text "Participant was successfully updated"
    click_on "Back"
  end

  test "destroying a Participant" do
    visit participants_url
    page.accept_confirm do
      click_on "Destroy", match: :first
    end

    assert_text "Participant was successfully destroyed"
  end
end
