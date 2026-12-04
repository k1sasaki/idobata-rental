require 'test_helper'

class WorksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @work = works(:one)
  end

  test "should get index" do
    get works_url
    assert_response :success
  end

  test "should get new" do
    get new_work_url
    assert_response :success
  end

  test "should create work" do
    assert_difference('Work.count') do
      post works_url, params: { work: { aka: @work.aka, identifier: @work.identifier, is_japanese: @work.is_japanese, original_title: @work.original_title, release_date_id: @work.release_date_id, sub_title: @work.sub_title, tags: @work.tags } }
    end

    assert_redirected_to work_url(Work.last)
  end

  test "should show work" do
    get work_url(@work)
    assert_response :success
  end

  test "should get edit" do
    get edit_work_url(@work)
    assert_response :success
  end

  test "should update work" do
    patch work_url(@work), params: { work: { aka: @work.aka, identifier: @work.identifier, is_japanese: @work.is_japanese, original_title: @work.original_title, release_date_id: @work.release_date_id, sub_title: @work.sub_title, tags: @work.tags } }
    assert_redirected_to work_url(@work)
  end

  test "should destroy work" do
    assert_difference('Work.count', -1) do
      delete work_url(@work)
    end

    assert_redirected_to works_url
  end
end
