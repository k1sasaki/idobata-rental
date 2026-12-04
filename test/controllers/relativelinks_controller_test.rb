require 'test_helper'

class RelativelinksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @relativelink = relativelinks(:one)
  end

  test "should get index" do
    get relativelinks_url
    assert_response :success
  end

  test "should get new" do
    get new_relativelink_url
    assert_response :success
  end

  test "should create relativelink" do
    assert_difference('Relativelink.count') do
      post relativelinks_url, params: { relativelink: { name: @relativelink.name, order: @relativelink.order, participant_id: @relativelink.participant_id, remarks: @relativelink.remarks, url: @relativelink.url, work_id: @relativelink.work_id } }
    end

    assert_redirected_to relativelink_url(Relativelink.last)
  end

  test "should show relativelink" do
    get relativelink_url(@relativelink)
    assert_response :success
  end

  test "should get edit" do
    get edit_relativelink_url(@relativelink)
    assert_response :success
  end

  test "should update relativelink" do
    patch relativelink_url(@relativelink), params: { relativelink: { name: @relativelink.name, order: @relativelink.order, participant_id: @relativelink.participant_id, remarks: @relativelink.remarks, url: @relativelink.url, work_id: @relativelink.work_id } }
    assert_redirected_to relativelink_url(@relativelink)
  end

  test "should destroy relativelink" do
    assert_difference('Relativelink.count', -1) do
      delete relativelink_url(@relativelink)
    end

    assert_redirected_to relativelinks_url
  end
end
