require 'test_helper'

class ThatdaysControllerTest < ActionDispatch::IntegrationTest
  setup do
    @thatday = thatdays(:one)
  end

  test "should get index" do
    get thatdays_url
    assert_response :success
  end

  test "should get new" do
    get new_thatday_url
    assert_response :success
  end

  test "should create thatday" do
    assert_difference('Thatday.count') do
      post thatdays_url, params: { thatday: { based_day_id: @thatday.based_day_id, certainly: @thatday.certainly, day: @thatday.day, exact_day: @thatday.exact_day, generation: @thatday.generation, month: @thatday.month, use: @thatday.use, year: @thatday.year, years_ago: @thatday.years_ago } }
    end

    assert_redirected_to thatday_url(Thatday.last)
  end

  test "should show thatday" do
    get thatday_url(@thatday)
    assert_response :success
  end

  test "should get edit" do
    get edit_thatday_url(@thatday)
    assert_response :success
  end

  test "should update thatday" do
    patch thatday_url(@thatday), params: { thatday: { based_day_id: @thatday.based_day_id, certainly: @thatday.certainly, day: @thatday.day, exact_day: @thatday.exact_day, generation: @thatday.generation, month: @thatday.month, use: @thatday.use, year: @thatday.year, years_ago: @thatday.years_ago } }
    assert_redirected_to thatday_url(@thatday)
  end

  test "should destroy thatday" do
    assert_difference('Thatday.count', -1) do
      delete thatday_url(@thatday)
    end

    assert_redirected_to thatdays_url
  end
end
