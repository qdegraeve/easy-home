require "rails_helper"

RSpec.describe Comment do
  let(:household) { create(:household) }
  let(:plant) { create(:plant, household:) }
  let(:pruning) { create(:task, household:, subject: plant, template_key: nil, title: "Tailler") }

  def comment(**attributes)
    build(:comment, plant:, **attributes)
  end

  def errors_of(record)
    record.validate
    record.errors
  end

  it "keeps a trimmed text of 2 000 characters at most" do
    expect(comment(body: "  Vu des cochenilles.  ").tap(&:validate).body).to eq("Vu des cochenilles.")
    expect(comment(body: " ")).not_to be_valid
    expect(comment(body: "a" * 2_001)).not_to be_valid
  end

  it "belongs to the household of its subject" do
    expect(comment(household: create(:household))).not_to be_valid
  end

  it "is written from a task of its element, or is on a task of the house" do
    bins = create(:task, household:, subject: nil, template_key: nil, title: "Poubelle jaune")
    other_plant_task = create(:task, household:, subject: create(:plant, household:), template_key: nil)

    expect(comment(task: pruning)).to be_valid
    expect(comment(task: pruning).via_task?).to be(true)
    expect(build(:comment, subject: bins, task: bins)).to be_valid
    expect(build(:comment, subject: bins, task: bins).via_task?).to be(false)
    expect(errors_of(comment(task: other_plant_task))).to include(:task)
    expect(errors_of(build(:comment, subject: pruning))).to include(:subject)
  end

  it "only carries a photo of its subject" do
    expect(comment(photo: create(:photo, plant:))).to be_valid
    expect(errors_of(comment(photo: create(:photo)))).to include(:photo)
  end

  describe "deletions" do
    it "goes with its element, and loses only the mention of a deleted task, its photo or its author" do
      photo = create(:photo, plant:)
      kept = create(:comment, plant:, task: pruning, photo:)
      removed = create(:comment, plant: create(:plant, household:))

      pruning.destroy!
      photo.destroy!
      kept.author.destroy!
      removed.subject.destroy!

      expect(kept.reload).to have_attributes(task: nil, photo: nil, author: nil)
      expect(described_class.exists?(removed.id)).to be(false)
    end

    it "goes with its task of the house" do
      bins = create(:task, household:, subject: nil, template_key: nil)
      create(:comment, subject: bins, task: bins)

      expect { bins.destroy! }.to change(described_class, :count).by(-1)
    end
  end
end
