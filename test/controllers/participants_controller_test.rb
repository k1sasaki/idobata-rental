require 'test_helper'

class ParticipantsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @participant = participants(:one)
  end

  test "should get index" do
    get participants_url
    assert_response :success
  end

  test "should get new" do
    get new_participant_url
    assert_response :success
  end

  test "should create participant" do
    assert_difference('Participant.count') do
      post participants_url, params: { participant: { actor_id: @participant.actor_id, aka: @participant.aka, author_id: @participant.author_id, birth_day_id: @participant.birth_day_id, business_name_id: @participant.business_name_id, character_id: @participant.character_id, death_day_id: @participant.death_day_id, deceased: @participant.deceased, desc: @participant.desc, director_id: @participant.director_id, distributor_id: @participant.distributor_id, player_id: @participant.player_id, producer_id: @participant.producer_id, real_name_id: @participant.real_name_id, role: @participant.role, work_id: @participant.work_id } }
    end

    assert_redirected_to participant_url(Participant.last)
  end

  test "should show participant" do
    get participant_url(@participant)
    assert_response :success
  end

  test "should get edit" do
    get edit_participant_url(@participant)
    assert_response :success
  end

  test "should update participant" do
    patch participant_url(@participant), params: { participant: { actor_id: @participant.actor_id, aka: @participant.aka, author_id: @participant.author_id, birth_day_id: @participant.birth_day_id, business_name_id: @participant.business_name_id, character_id: @participant.character_id, death_day_id: @participant.death_day_id, deceased: @participant.deceased, desc: @participant.desc, director_id: @participant.director_id, distributor_id: @participant.distributor_id, player_id: @participant.player_id, producer_id: @participant.producer_id, real_name_id: @participant.real_name_id, role: @participant.role, work_id: @participant.work_id } }
    assert_redirected_to participant_url(@participant)
  end

  test "should destroy participant" do
    assert_difference('Participant.count', -1) do
      delete participant_url(@participant)
    end

    assert_redirected_to participants_url
  end
end
