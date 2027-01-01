require 'rails_helper'

RSpec.describe "movements/new", type: :view do
  let(:work) { create(:work) }
  let(:movement) { work.movements.build }

  before do
    assign(:work, work)
    assign(:movement, movement)
  end

  it "renders the new movement form" do
    render

    assert_select "form[action=?][method=?]", work_movements_path(work), "post"
  end
end
